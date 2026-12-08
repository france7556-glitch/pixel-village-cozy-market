---
title: ADR-001 Core Design Consensus (D1-D6)
aliases:
  - ADR-001
  - Core Design Consensus
  - D1-D6
tags:
  - pixel-village
  - adr
  - decision
  - consensus
updated: 2026-12-08
status: accepted
---

# ⚖️ ADR-001: Core Design Consensus (D1–D6)

- **วันที่ตัดสินใจ:** 2026-12-08
- **สถานะ:** `Accepted` (4/4 Sign-Off จากทีมผู้เชี่ยวชาญ `gameplay`, `world`, `tech`, `growth` หลังถกเถียง 3 รอบ และได้รับอนุมัติจากผู้ใช้)
- **บริบท:** ก่อนเริ่มพัฒนา *Pixel Village: Cozy Market [2D]* ทีมได้ถกเถียงประเด็นสำคัญที่มี Tradeoff ขัดแย้งกัน 6 ข้อ เพื่อให้ทุกฝ่ายออกแบบบนฐานเดียวกัน 100%

---

## D1: 2D Engine, Avatar Identity & Mobile Touch
- **จุดที่ขัดกันตอนแรก:**
  - `tech` เสนอ Pure `ScreenGui` 2D (`480×270`) เพื่อ 60 FPS และภาพ 8-bit คมแท้
  - `growth` เตือนว่าผู้เล่น Roblox หวงตัวตน 3D Avatar และ Tile `16×16` บนความสูง `270px` จะเล็กเกินนิ้วโป้งบนมือถือ
  - `world` ค้านการเอาสีไป Tint บนพื้นแมพเพื่อเปลี่ยนฤดู เพราะจะทำลาย Hue-Shifting ของ Pixel Art
- **ข้อสรุป (4/4 Sign-Off):**
  1. ใช้ **Pure `ScreenGui` 2D (`ResampleMode.Pixelated`) + `LDtk` + `16×16` Tile** (ตัด 3D Camera / 3D Character บนแมพออก)
  2. แยก **Platform-Aware Virtual Zoom:** PC `270 px` / **Mobile `180–192 px`** (1 Tile ใหญ่ ~38–44pt) + **Smart Tap Magnetism (0.5 tile)** + **Hold-to-Action**
  3. เชื่อมตัวตน Roblox Avatar ผ่าน **Auto-Color Sync (`HumanoidDescription`) + HeadShot Portrait (`GetUserThumbnailAsync`)** บนป้ายร้าน/หน้าบ้าน + แจกหมวก Pixel ฟรีใน 3 นาทีแรก
  4. ใช้ **Warm-Grayscale Tint** เฉพาะสีตัวละคร/ผ้าใบ/หลังคา/Mutation แต่การเปลี่ยนฤดูต้องใช้ **Swap Pre-baked Terrain Chunk Atlas** เท่านั้น
- **ผลลัพธ์:** ได้ภาพ 8-bit คมแท้ 60 FPS บนมือถือโดยไม่เสียความผูกพันกับ Avatar — ดู [[02 - World Map & 8-bit Art]] และ [[03 - Technical Architecture]]

---

## D2: Cozy vs. Tycoon & Stamina
- **จุดที่ขัดกันตอนแรก:**
  - `gameplay` เสนอตัด Hard Stamina และใส่ระบบ Semi-Auto Tycoon
  - `growth` เตือนเรื่อง **"กำแพง 15 นาที"** (ผู้เล่นรอพืชโตนานจนออกเกม) และกลัว Semi-Auto จะทำให้เกมกลายเป็น AFK Simulator ที่ไม่ต้องลงมือเล่น
- **ข้อสรุป (4/4 Sign-Off):**
  1. **ตัด Hard Stamina ทิ้งถาวร** เปลี่ยนเป็น **Well-Fed Buff** + ระบบ **3 Food Sinks** (กินเองรับบัฟ / ป้อน Helper Treats เร่ง 2x / ขายอาหารราคา 2.5–3x)
  2. แบ่งพืชเป็น **3 Speed Tiers** (`20–90 วิ` / `2–12 นาที` / `1–4 ชม.`) เพื่อรักษาจังหวะทั้งต้นเกม กลางเซสชัน และ D1 Return
  3. ใช้กฎ **60/40 Semi-Auto:** Passive สร้างรายได้ฐาน ~60% (พร้อม **Offline Cap 6 ชม. ฟรี / 12 ชม. Gamepass**) ส่วน Active เก็บมือ/ช่วยเพื่อนเป็นทางเดียวที่ได้ **Giant/Golden/Rainbow Mutation** และ **Star Stamps (★)**
- **ผลลัพธ์:** เล่นเพลินไม่สะดุด ไม่บังคับหยุด แต่การลงมือเล่นเองคุ้มกว่าการ AFK เสมอ — ดู [[01 - Game Systems & Economy]] และ [[Dropped & Deferred Log]]

---

## D3: จุด Spawn & Fast Travel
- **จุดที่ขัดกันตอนแรก:**
  - `world` อยากให้ Spawn หน้าน้ำพุกลาง Town Square เพื่อโชว์ความอลังการของเมือง
  - `gameplay` และ `growth` ยืนกรานว่าต้อง Spawn หน้าแปลงตัวเองเพื่อจบ Hook เก็บผัก-ขายของใน 30–60 วิแรกให้ได้
- **ข้อสรุป (4/4 Sign-Off):**
  - ใช้ **Hybrid Sightline Spawn:** ผู้เล่นเกิดหน้าบ้านตัวเองเสมอ โดยผู้เล่นใหม่จะถูกจัดลง **แปลงด้านในสุดที่ติดขอบ Town Square** + มี Turnip โตพร้อมเก็บ 3 ต้น + Roadside Stall หน้าบ้าน เดินเพียง **3–6 วินาที** ถึงจัตุรัส
  - มีเฉพาะปุ่ม **`Home` ฟรี** (วาร์ปกลับบ้าน) **ไม่มีปุ่มวาร์ปตรงเข้าตลาด** เพื่อคงเสน่ห์การเดินผ่านบ้านเพื่อนและแผงร้านในหมู่บ้าน
- **ผลลัพธ์:** ได้ทั้ง Instant 30s Hook และ Social Sightline ไปพร้อมกัน — ดู [[01 - Game Systems & Economy]]

---

## D4: จำนวนผู้เล่น, ขนาดแมพ & Geometry Math
- **จุดที่ขัดกันตอนแรก:**
  - `growth` เสนอ 4–6 คนต่อเซิร์ฟ, `world` เสนอ 8 คนบนแมพ `96×72`
  - ในรอบทบทวน `world` ตรวจเจอปัญหา Geometry ว่าหากให้ 8 แปลงขยาย Exterior ถึง `24×20` (`3,840` ช่อง) จะกินพื้นที่ถึง **75%** ของแมพ `80×64` (`5,120` ช่อง) จนไม่เหลือที่ให้เมืองและธรรมชาติ
- **ข้อสรุป (4/4 Sign-Off):**
  1. รองรับ **8 ผู้เล่น/เซิร์ฟเวอร์แบบ Seamless** บนแมพ **`80×64 Tiles` (`5×4 = 20 Chunks`)**
  2. จัดแปลงเป็น **4 คู่แฝด (`1-2`, `3-4`, `5-6`, `7-8`)** มี **Shared Garden Gate** + **Friend-Proximity Assignment**
  3. ล็อก **Exterior Plot สูงสุดที่ `16×14`** (`1,792` ช่อง = **35% ของแมพ** เหลือ 65% ให้ Town Square, แม่น้ำ, ป่า และ Hooks)
  4. ย้าย **Tier 3 (`24×20`)** ใน Update 2 ไปเป็น **Private Backyard / Greenhouse Zone** หลังบ้าน (Fade `0.25s`) เพื่อไม่ให้เมืองแน่นและกันมือถือแลคจากเครื่องแปรรูป
- **ผลลัพธ์:** แมพกะทัดรัด เดินสนุก มีชีวิตชีวา คุมงบ Art และ 60 FPS ได้จริง — ดู [[02 - World Map & 8-bit Art]]

---

## D5: ตลาดผู้เล่น & Direct Trade
- **จุดที่ขัดกันตอนแรก:**
  - `gameplay` เสนอให้ใส่ Direct Trade Lv.3 + Escrow ตั้งแต่ MVP
  - `tech` และ `growth` เตือนว่า Direct Trade เสี่ยง Dupe Exploit สูงและกินเวลา QA หนักมากในช่วง Launch
- **ข้อสรุป (4/4 Sign-Off):**
  - MVP ใช้ **Dual-Layer Physical Market** (Roadside Stall ขาย NPC + 8 Town Square Stalls ขาย P2P ด้วย **Price Band `80–180%`** + **5% Tax** + Server Escrow Buyout ทันที)
  - **ตัด Global Auction House ทิ้งถาวร** (ทำลายฟีลหมู่บ้าน Cozy)
  - **เลื่อน Direct Trade Lv.3 ไป Update 2 (Optional ตามเสียงผู้เล่น)**
- **ผลลัพธ์:** เศรษฐกิจปลอดภัย Zero-Scam และเปิดเกมได้เร็วขึ้น — ดู [[01 - Game Systems & Economy]] และ [[Dropped & Deferred Log]]

---

## D6: การหั่น MVP Scope (6–8 สัปดาห์)
- **จุดที่ขัดกันตอนแรก:**
  - หากใส่ House/Shop Interiors, Mine Dungeon, 4 ฤดู และ Pets ตั้งแต่แรก งาน Art & Code จะบานเกิน 6 เดือนและเสี่ยงไม่จบ
- **ข้อสรุป (4/4 Sign-Off):**
  1. **MVP โฟกัสคุณภาพแน่น:** ฤดู **Spring + Day/Night + ฝนตก**, **Outdoor Counter Stalls** (3 ซุ้มกลางแจ้งแทนห้อง Interior), **Plot 2 ขั้น (`10×10 → 16×14`)**, คุม Art 4–6 Atlas
  2. **ดึง 2 ฟีเจอร์ ROI สูงเข้า MVP:** **Neighbor Watering** (Daily Cap 10 ครั้ง/วัน) และ **8-bit Photo Mode** เพราะต้นทุนทำต่ำมากแต่สร้าง Friend Loop & TikTok Viral ได้ตั้งแต่วันแรก
  3. **วาง 4 Future Hooks** บนแมพตั้งแต่วันแรก และแยก **Interior / Cooking / Pets** → Update 1, **Backyard Tier 3 / Harbor / Specialization** → Update 2, **Mine / Broken Bridge** → Update 3, **Summer/Autumn/Winter** → Seasonal LiveOps
- **ผลลัพธ์:** ส่งเกมถึงมือผู้เล่นวัด KPI จริงได้ใน 6–8 สัปดาห์ พร้อมทางขยายชัดเจน — ดู [[04 - Growth, Monetization & Roadmap]] และ [[Dropped & Deferred Log]]

---

## 🔗 เอกสารที่เกี่ยวข้อง
- [[00 - Home]]
- [[ADR-002 Language, Workflow & Second Brain]]
- [[Dropped & Deferred Log]]
- [[DevLog]]
