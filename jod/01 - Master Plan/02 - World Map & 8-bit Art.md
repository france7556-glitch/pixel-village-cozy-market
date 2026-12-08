---
title: 02 - World Map & 8-bit Art
aliases:
  - World Map
  - Art Direction
  - Overworld
tags:
  - pixel-village
  - master-plan
  - world
  - art-direction
  - map
updated: 2026-12-08
status: approved
---

# 🗺️ 02 — World Map & 8-bit Art Direction

> เอกสารส่วนหนึ่งของแผนแม่บท [[00 - Home]] | อ้างอิงมติ **D1, D3, D4, D6** จาก [[ADR-001 Core Design Consensus (D1-D6)]]

---

## 1. ผังโลก Overworld MVP (`80×64 Tiles`)

- **ขนาดรวม:** `80 × 64 Tiles` = `5,120 Tiles` แบ่งเป็น **`5 × 4 = 20 Pre-baked Terrain Chunks`** (Chunk ละ `16×16 tiles` = `256×256 px`)
- **Geometry Verified:** 8 แปลง × `16×14` = `1,792` ช่อง (**35% ของแมพ**) เหลือ **65%** (`3,328` ช่อง) สำหรับ Town Square, ถนน, แม่น้ำตกปลา, ป่าเก็บของ และ Future Hooks
- **ระยะเดิน:** จากทุกแปลงถึงกลาง **Town Square** ใช้เวลาเพียง **3–6 วินาที**

```text
                [NORTH: Whispering Woods & Teasers]
   +--------------------+--------+--------------------+
   | [Broken Bridge]    | [Mine] |   Pine Forest      |
   | (Future Expansion) |(Sealed)| (Foraging/Timber)  |
   +---------+----------+---+----+----------+---------+
             |              |               | [Seasonal Arch]
   +---------+--------+     |     +---------+--------+ (Locked)
   | Plot 1 <-> Plot 2|     |     | Plot 5 <-> Plot 6|
   | (16x14)   (16x14)|     |     | (16x14)   (16x14)|
   +---------+--------+-----+-----+---------+--------+
   |  WEST MEADOW     | TOWN SQUARE|  EAST ORCHARD   |== River &
   | (Shared Gates)   | [Fountain] | (Shared Gates)  |  Watermill
   |                  | [8 Stalls] |                 |  & Fishing
   +---------+--------+ [3 Booths] +--------+--------+   Spots
   | Plot 3 <-> Plot 4| [Board]    | Plot 7 <-> Plot 8|
   | (16x14)   (16x14)|     |      | (16x14)   (16x14)|
   +---------+--------+-----+------+--------+--------+
                            |                        |
   +------------------------+------------------------+
   |    Shoreline Path  [Ferry Pier - Future] [Dock] |
   +-------------------------------------------------+
                 [SOUTH: Future Harbor Hook]
```

### 1.1 ระบบ 8 แปลงผู้เล่น (4 คู่แฝด Seamless)
- แบ่งเป็น **West Meadow (Plots 1–4)** และ **East Orchard (Plots 5–8)**
- จับคู่ **4 คู่แฝด:** `1-2`, `3-4`, `5-6`, `7-8` แต่ละคู่มี **Shared Garden Gate** เปิดทางลัดเชื่อมสวนกันเมื่อเป็นเพื่อนกัน
- **Friend-Proximity Assignment:** Server จับเพื่อนลงแปลงข้างกันอัตโนมัติ และจัดผู้เล่นใหม่ลงแปลงด้านในที่ใกล้ **Town Square** ที่สุดก่อน (Priority Order) เพื่อให้เห็นตลาดทันทีที่เกิด
- แปลงที่ยังไม่มีเจ้าของ แสดงเป็นทุ่งดอกไม้ป่าพร้อมป้ายไม้ *"For Sale"*

### 1.2 Plot Progression (ล็อก Exterior Footprint ป้องกันแมพแน่น)
| ขั้น | เฟส | ขนาดพื้นที่ | รายละเอียด |
|---|---|---|---|
| **Tier 1 (Starter)** | MVP | `10×10` (ในกรอบ `16×14`) | บ้าน Lv.1 (`4×4` บนพื้นที่สำรอง `6×6`), ดินพรวนพร้อม Turnip 3 ต้น, Roadside Stall, เครื่องแปรรูป ≤ 2, Helper ≤ 1 |
| **Tier 2 (Expanded)** | MVP | `16×14` เต็ม Exterior Slot | บ้านอัปเกรด Lv.2–3, เครื่องแปรรูป ≤ 6, Helper ≤ 2, เฟอร์นิเจอร์ตกแต่ง 25–30 ชิ้น |
| **Tier 3 (Private Backyard)** | Update 2 | `24×20` (Zone แยกหลังบ้าน) | เข้าผ่านประตูรั้วหลังบ้าน (`ZoneTransition` Fade `0.25s`), เครื่องแปรรูป ≤ 12, Helper ≤ 4 — ไม่กิน Overworld และไม่ถ่วง FPS ในเมือง |

### 1.3 Outdoor Counter Stalls (MVP แทนห้อง Interior)
รอบน้ำพุกลาง **Town Square** มี 3 ซุ้มเปิดกลางแจ้ง เดินชนเคาน์เตอร์ซื้อขาย/รับเควสได้ทันทีโดยไม่ต้องโหลดห้อง:
1. **General Store Booth** (เมล็ดพันธุ์, ปุ๋ย, ไอเทมพื้นฐาน)
2. **Carpenter & Decor Booth** (อัปเกรดบ้าน/แปลง, เครื่องแปรรูป, เฟอร์นิเจอร์หมุนเวียนรายวัน)
3. **Town Board** (Daily Orders รับ ★, Daily Hot Item, Town Donation Board)

### 1.4 4 Future-Proof Map Hooks (วางตั้งแต่วันแรก)
| Hook | ทิศ | ปลดล็อกใน |
|---|---|---|
| **Broken Bridge** | ตะวันตกเฉียงเหนือ (NW) | [[04 - Growth, Monetization & Roadmap\|Update 3]] (Community Event ซ่อมสะพาน) |
| **Sealed Mine Cave** | เหนือ (N) | [[04 - Growth, Monetization & Roadmap\|Update 3]] (Mine Dungeon แยก Layer) |
| **Seasonal Archway** | ตะวันออกเฉียงเหนือ (NE) | [[04 - Growth, Monetization & Roadmap\|Seasonal LiveOps]] (Festival Lawn) |
| **Ferry Pier** | ใต้ (S) | [[04 - Growth, Monetization & Roadmap\|Update 2]] (Sunset Beach & Travelling Merchant) |

---

## 2. มาตรฐานงานศิลป์ 8-bit / Hi-Bit

### 2.1 Grid, Sprites & Atlas Budget
- **Base Tile:** `16 × 16 px`
- **Character Paper-Doll:** `16 × 24 px` (สูง 1.5 tiles เพื่อให้เห็นหมวก ทรงผม และเครื่องมือชัดเจน)
- **Atlas Budget (MVP):** คุมไม่เกิน **4–6 Sprite Sheets** ขนาดสูงสุด **`1024 × 1024 px`** (ป้องกัน Roblox ย่อความละเอียดอัตโนมัติ)
- **Anti-Bleed Rule:** ใส่ **1–2 px Extruded Padding** รอบทุกเฟรมใน Sprite Sheet กันเส้นขอบแตกเวลา Zoom
- **3-Direction + Mirror Flip:** วาดเฉพาะ หน้า / หลัง / ข้าง (หันขวาใช้ `ImageRectSize.X` ติดลบ) ลดงาน Animation ลง 25%
- **Map Authoring Tool:** ใช้ **`LDtk`** (ฟรี, Auto-Layer ไว) Export เป็น Luau Module + 20 Chunks (และใน **Phase 0** ใช้ Procedural 8-bit Placeholder Textures ผ่าน `EditableImage` + Frame Fallback ก่อนเพื่อให้รันทดสอบได้ทันที — ดู [[ADR-002 Language, Workflow & Second Brain]])

### 2.2 Color Palette & Tinting Rules
- **โทนสี:** **Cozy Warm Pastel-Earth (~36–48 สี)** สบายตา ไม่แสบตา
- **Soft Colored Outlines:** ใช้เส้นขอบสีน้ำตาลเข้ม/ม่วงเข้ม (`#3A2820` / `#2E263D`) **ห้ามใช้สีดำสนิท `#000000`**
- **Warm-Grayscale + `ImageColor3` Tint (อนุญาตเฉพาะ):** สีผิว, สีผม, ชุดพื้นฐาน, หลังคา, ผ้าใบแผงตลาด และ Crop Mutations
- **กฎเหล็กเปลี่ยนฤดู:** **ห้ามใช้ Color Tint เปลี่ยนฤดูบนพื้นแมพเด็ดขาด** — ต้องเปลี่ยนฤดูด้วย **Swap Pre-baked Terrain Chunk Atlas** (20 Chunks/ฤดู) เพื่อรักษา Hue-Shifting ที่สวยงาม

### 2.3 Avatar Identity Combo (เชื่อมตัวตนผู้เล่น Roblox)
1. **Auto-Color Sync:** ดึงสีผิว/ผม/ชุดจาก `GetHumanoidDescriptionFromUserIdAsync` (ห่อ `pcall` + fallback) มาใส่ตัวละคร 2D ตอนเข้าเกมครั้งแรก
2. **Roblox HeadShot Portrait:** ใช้ `GetUserThumbnailAsync` ใส่กรอบไม้พิกเซลบนป้ายหน้าบ้าน ป้ายแผงตลาด และหน้า Profile
3. **Free Pixel Hat:** แจกหมวก Pixel ฟรีชิ้นแรกภายใน 3 นาทีแรกของการเล่น

---

## 3. บรรยากาศมีชีวิต (Living World), Audio & Typography

- **Day/Night Cycle (~15 นาที/วัน):** 2D Color Tint Overlay 4 ช่วงเวลา:
  - เช้า (ทองอุ่น) → เที่ยง (ใสสว่าง) → เย็น (ส้มพีช `#FFB07C`) → ค่ำ (ครามอุ่น `#2B3566`)
  - กลางคืนเปิด **Additive Warm Lantern Glow `#FFD97D`** รอบโคมไฟ/หน้าต่าง + หิ่งห้อยริมน้ำ
- **Weather (MVP 2 แบบ):**
  - แดดใส (Sunny)
  - ฝนตกพิกเซล (Rain — รดน้ำแปลงให้ฟรีทั้งเซิร์ฟเวอร์ + เสียงฝนเบาๆ)
- **Audio:**
  - Soft Lo-fi Chiptune BGM แยกตามโซน/ช่วงเวลา
  - Tactile 8-bit SFX (เก็บผักไล่สเกลโน้ตสูงขึ้น, เหรียญ *chime*, เสียงฝีเท้าต่างกันตามพื้นดิน/หิน/ไม้)
- **Typography / Font Rule:**
  - ใช้ Pixel Font สำหรับตัวเลขและภาษาอังกฤษ
  - ใช้ Bitmap/Sans ที่คมและอ่านง่ายสำหรับ **ภาษาไทย** เพื่อไม่ให้สระและวรรณยุกต์ซ้อนกัน

---

## 🔗 เอกสารที่เกี่ยวข้อง
- [[00 - Home]]
- [[01 - Game Systems & Economy]] — พืช, แผงตลาด และ Co-op บนแมพนี้
- [[03 - Technical Architecture]] — โครงสร้าง Rendering 20 Chunks, Y-Sort และ Lighting2D
- [[ADR-001 Core Design Consensus (D1-D6)]] — เหตุผลเรื่อง `80×64`, `16×14` Footprint และ Swap Atlas
- [[Dropped & Deferred Log]] — Interior, Mine, 3 ฤดูที่เหลือที่เลื่อนไป Update 1–3
