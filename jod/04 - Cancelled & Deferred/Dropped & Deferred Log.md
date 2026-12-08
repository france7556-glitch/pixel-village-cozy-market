---
title: Dropped & Deferred Log
aliases:
  - Dropped Log
  - Deferred Log
  - Cancelled Features
tags:
  - pixel-village
  - cancelled
  - deferred
  - scope
updated: 2026-12-08
status: active
---

# 🚫 Dropped & Deferred Log (สิ่งที่ยกเลิก & เลื่อนเฟส)

> บันทึกทุกฟีเจอร์และแนวคิดที่ถูก **ตัดทิ้งถาวร (Cancelled)** หรือ **เลื่อนไปอัปเดตภายหลัง (Deferred)** พร้อมเหตุผลและแนวทางทดแทน เพื่อป้องกันไม่ให้กลับมาทำซ้ำโดยไม่ตั้งใจ — อ้างอิง [[ADR-001 Core Design Consensus (D1-D6)]] และ [[04 - Growth, Monetization & Roadmap]]

---

## ❌ ส่วนที่ 1: ยกเลิก / ตัดทิ้งถาวร (Cancelled / Cut Permanently)

| รายการที่ตัดทิ้ง | วันที่ตัด | เหตุผลที่ตัดทิ้ง | สิ่งที่ใช้ทดแทน |
|---|---|---|---|
| **Hard Stamina / Energy Bar** | 2026-12-08 | บังคับให้ผู้เล่นหยุดเล่นกลางคัน ขัดกับฟีล Cozy + ทำลาย Retention ช่วง 15 นาทีแรกบน Roblox ([[ADR-001 Core Design Consensus (D1-D6)#D2: Cozy vs. Tycoon & Stamina\|D2]]) | **Well-Fed Buff** (ให้รางวัลแทนการลงโทษ) + **3 Food Sinks** (กินรับบัฟ / ป้อน Helper Treats 2x / ขายแพง) |
| **Global Auction House (ตลาดประมูลกลางข้ามเซิร์ฟ)** | 2026-12-08 | ทำลายบรรยากาศการเดินชมแผงร้านในหมู่บ้าน เกิดภาวะเงินเฟ้อ/ปั่นราคาข้ามเซิร์ฟง่าย และกินเวลาพัฒนา Backend สูง ([[ADR-001 Core Design Consensus (D1-D6)#D5: ตลาดผู้เล่น & Direct Trade\|D5]]) | **Dual-Layer Physical Market** (Roadside Stall ขาย NPC + 8 Town Square Stalls ขาย P2P ด้วย Price Band `80–180%`, Tax `5%`, Server Escrow Buyout) |
| **3D Flat / Orthographic Camera + 3D Character บนแมพ** | 2026-12-08 | ภาพ 8-bit ไม่คมแท้ (มี Perspective/Aliasing), โหลด 3D Character & Physics กิน Memory มือถือ และจัด Y-Sort/Pixel Scaling ยาก ([[ADR-001 Core Design Consensus (D1-D6)#D1: 2D Engine, Avatar Identity & Mobile Touch\|D1]]) | **Pure `ScreenGui` 2D Engine** (`ResampleMode.Pixelated`, `CharacterAutoLoads = false`) + **Auto-Color Sync & Roblox HeadShot Portrait** |
| **Season Color-Tinting บนพื้นแมพชุดเดียว** | 2026-12-08 | เอา `ImageColor3` ย้อมทับพื้นแมพทั้งผืนทำลาย Hue-Shifting ทำให้ภาพ Pixel Art ตุ่นและสกปรก ([[ADR-001 Core Design Consensus (D1-D6)#D1: 2D Engine, Avatar Identity & Mobile Touch\|D1]]) | **Swap Pre-baked Terrain Chunk Atlas** (เปลี่ยนชุด 20 Chunks แยกตามฤดู) และจำกัด Tint เฉพาะตัวละคร/ผ้าใบ/หลังคา/Mutation |
| **ปุ่มวาร์ปตรงเข้าตลาด (Instant Market Teleport)** | 2026-12-08 | ทำให้ผู้เล่นไม่เดินผ่านบ้านเพื่อน แปลงคู่แฝด และแผงร้านในหมู่บ้าน ทำลาย Social Sightline ([[ADR-001 Core Design Consensus (D1-D6)#D3: จุด Spawn & Fast Travel\|D3]]) | แมพกะทัดรัด `80×64` เดิน 3–6 วิถึงตลาด + มีเฉพาะปุ่ม **`Home` ฟรี** สำหรับกลับบ้าน |
| **8 แปลง Exterior ขนาด `24×20` บน Overworld เดียวกัน** | 2026-12-08 | กินพื้นที่ถึง `3,840 / 5,120` ช่อง (**75%** ของแมพ `80×64`) จนไม่เหลือที่ให้ Town Square แม่น้ำ และป่า แถมถ่วง FPS มือถือ ([[ADR-001 Core Design Consensus (D1-D6)#D4: จำนวนผู้เล่น, ขนาดแมพ & Geometry Math\|D4]]) | ล็อก Exterior Slot สูงสุด **`16×14`** (35% ของแมพ) และย้าย Tier 3 (`24×20`) ไปเป็น **Private Backyard Zone** หลังบ้านใน Update 2 |
| **Pay-to-Win / Lootbox Gacha / ขาย Star Stamps (★) ด้วย Robux** | 2026-12-08 | ขัดกับจุดยืน Cozy Fair-Play และทำลายความเชื่อใจของผู้เล่นในระยะยาว ([[04 - Growth, Monetization & Roadmap]]) | QoL Gamepasses, Direct-Buy Cosmetics Packs (เห็นของตรงๆ) และ Server-Wide Social Boost |

---

## ⏳ ส่วนที่ 2: เลื่อนไปอัปเดตหลัง MVP (Deferred to Update 1–3 & LiveOps)

> ทุกข้อด้านล่าง **ไม่ได้ตัดทิ้งถาวร** แต่เลื่อนออกเพื่อคุม MVP ให้ส่งทดสอบจริงได้ใน **6–8 สัปดาห์** และคุมงบ Pixel Art ที่ **4–6 Atlas** ([[ADR-001 Core Design Consensus (D1-D6)#D6: การหั่น MVP Scope (6–8 สัปดาห์)|D6]])

| ฟีเจอร์ที่เลื่อน | เป้าหมายอัปเดต | เหตุผลที่เลื่อนจาก MVP | การเตรียม Hook ไว้ตั้งแต่ MVP |
|---|---|---|---|
| **House & Shop Interiors (เข้าห้องด้านใน + แต่งในบ้าน + สมุดเยี่ยม)** | **Update 1** *(สัปดาห์ 2–3 หลัง Launch)* | ต้องวาด Interior Tileset/Furniture เพิ่มและทำ Zone Loading — ใน MVP ใช้ **Outdoor Counter Stalls** 3 ซุ้มรอบน้ำพุแทน | จอง Footprint บ้าน `6×6` (`HouseLevel 1..3`) และออกแบบ `ZoneTransition` (Fade `0.25s`) ไว้รองรับ |
| **Kitchen Cooking Recipes (ระบบทำอาหารในครัว)** | **Update 1** | ผูกกับ House Interior เพื่อให้ Update 1 มี Theme *"Cozy Home & Friends"* แน่นและครบชุด | MVP ใช้เครื่องแปรรูป 2 แบบ (Preserves Jar / Bakery-Juice Oven) + ระบบ `WellFed` รองรับสูตรเพิ่มใน Registry แล้ว |
| **Pixel Companion Pets (สัตว์เลี้ยงพิกเซล)** | **Update 1** | ลดภาระ Sprite Animation & AI Entity Budget ช่วง Launch | ออกแบบ Entity Pool และ SpriteFactory ให้เพิ่ม Companion Entity ได้ทันที |
| **Plot Tier 3 (`24×20` Private Backyard / Greenhouse)** | **Update 2** *(สัปดาห์ 5–6 หลัง Launch)* | คุม Entity Budget & เศรษฐกิจ MVP ที่ `50–15,000 G` (Tier 1–2) และสร้างเหตุผลให้ผู้เล่นเก่ากลับมาเล่น | `Profile.Plot.Tier` รองรับค่า `3` แล้ว และใช้ระบบ `ZoneTransition` ผ่านประตูรั้วหลังบ้าน |
| **Ferry Pier, Sunset Beach, Travelling Merchant, Shop Specialization & Town Museum** | **Update 2** | ป้องกัน Feature Bloat ช่วง Launch และสร้าง Major Content Wave แรกหลังเปิดเกม | วาง Hook **`Ferry Pier`** ไว้ทางทิศใต้ของแมพ `80×64` ตั้งแต่วันแรก |
| **Direct Trade Lv.3 (เทรดของตรงระหว่างผู้เล่น)** | **Update 2 *(Optional)*** | เสี่ยง Dupe/Scam Exploit และกินเวลา QA หนัก — รอดูเสียงเรียกร้องจริงจากผู้เล่นหลัง Launch | Physical Stalls + Escrow Buyout ครอบคลุมการซื้อขาย P2P ใน MVP & Update 1 แล้ว |
| **Mine Dungeon (ดันเจี้ยนเหมือง + แร่/คราฟต์)** | **Update 3** *(เดือนที่ 2–3)* | เป็น Gameplay Loop แยก (Combat/Mining Layer) กินเวลาทำ Map + Art + Balance สูง | วาง Hook **`Sealed Mine Cave`** ไว้ทางทิศเหนือของแมพ `80×64` ตั้งแต่วันแรก |
| **Broken Bridge & North-West Expansion Zone** | **Update 3** | ใช้เป็น Community Event ให้ผู้เล่นร่วมมือกันซ่อมสะพานปลดล็อกโซนใหม่ | วาง Hook **`Broken Bridge`** ไว้ทิศตะวันตกเฉียงเหนือ (NW) ตั้งแต่วันแรก |
| **3 ฤดูที่เหลือ (Summer, Autumn, Winter) & Festival Lawn** | **Seasonal LiveOps** *(Major ทุก 6–8 สัปดาห์)* | ต้องวาด Pre-baked Terrain Chunk Atlas แยก 20 Chunks ต่อฤดู (คุม Art MVP ที่ Spring ก่อน) | วาง Hook **`Seasonal Archway`** ทิศ NE + สถาปัตยกรรม ChunkManager รองรับ Swap Atlas ทันที |

---

## 🔗 เอกสารที่เกี่ยวข้อง
- [[00 - Home]]
- [[ADR-001 Core Design Consensus (D1-D6)]]
- [[04 - Growth, Monetization & Roadmap]]
- [[Future Ideas]]
