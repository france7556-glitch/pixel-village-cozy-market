---
title: 01 - Game Systems & Economy
aliases:
  - Game Systems
  - Economy Design
tags:
  - pixel-village
  - master-plan
  - gameplay
  - economy
updated: 2026-12-08
status: approved
---

# 🎮 01 — Game Systems & Economy Design

> เอกสารส่วนหนึ่งของแผนแม่บท [[00 - Home]] | อ้างอิงมติการออกแบบจาก [[ADR-001 Core Design Consensus (D1-D6)]] (โดยเฉพาะ **D2, D3, D5, D6**)

---

## 1. Core Gameplay Loop ("Hands-on Craft, Automated Logistics")

```mermaid
flowchart LR
    A["ปลูก & เก็บผัก (3 Speed Tiers)"] --> B["แปรรูปในเครื่อง (มูลค่า 2–3x)"]
    A --> C["ตกปลา / เก็บของป่า"]
    B --> D["ตั้งขาย Dual-Layer Market (NPC + P2P)"]
    C --> D
    D --> E["รับ Gold Coins & Star Stamps"]
    E --> F["อัปเกรดแปลง / จ้าง Pixel Helpers / แต่งบ้าน"]
    F --> A
    E --> G["กิน Well-Fed Buff / ป้อน Helper Treats"]
    G --> A
    H["Co-op: รดน้ำเพื่อน & Market Rush"] --> E
```

### จังหวะการเล่นตามช่วงเวลา (Session Arc)
1. **30 วินาทีแรก (Instant Hook):**
   - เกิดหน้าบ้านตัวเอง ([[ADR-001 Core Design Consensus (D1-D6)#D3: จุด Spawn & Fast Travel|Hybrid Sightline Spawn]]) เจอ **Turnip โตพร้อมเก็บ 3 ต้น**
   - แตะเก็บ (*ป๊อป!*) → เดิน 4 ก้าววางบน **Roadside Stall** → NPC เดินมาซื้อทันทีได้ Gold → กดปลดล็อกแปลงดินเพิ่มและปลูกเมล็ดชุดแรก (รอบแรกโตใน **20 วิ**)
2. **5 นาทีแรก (First Power Spike):**
   - ซื้อเครื่องแปรรูปชิ้นแรก (**Preserves Jar** หรือ **Bakery/Juice Oven**) อัปมูลค่าสินค้า **2–2.5x**
   - ลองมินิเกมตกปลาที่แม่น้ำฝั่งตะวันออก ([[02 - World Map & 8-bit Art]])
   - เดิน 3–6 วินาทีเข้า **Town Square** เช็ก **Daily Hot Item** และรับหมวก Pixel ฟรีชิ้นแรก
3. **1 ชั่วโมง (Semi-Auto Village):**
   - วาง **Wooden Sprinkler**, จ้าง **Pixel Helpers** (MVP สูงสุด 2 ตัว: **Harvester** เก็บผักพื้นฐาน + **Shopkeeper** เฝ้าแผงขาย NPC)
   - ร่วม Co-op Event **Harvest Train Rush** (เกิดทุก 30 นาที)
   - เริ่มตกแต่งแปลงด้วยเฟอร์นิเจอร์ 25–30 ชิ้น
4. **ระยะยาว (Days & Weeks):**
   - สะสม **Village Almanac** (3 หมวดใน MVP: Crops/Mutations, Fish, Decor/Recipes)
   - ขยายแปลงเป็น Tier 2 (`16×14`) และอัปเกรดบ้านภายนอก Lv.1–3
   - ต่อยอดสู่ Update 1–3 (ดู [[04 - Growth, Monetization & Roadmap]])

---

## 2. Tempo, Crop Tiers & Well-Fed System

### 2.1 Crop Speed Tiers (10–12 ชนิดใน MVP)
ออกแบบ 3 ระดับความเร็วเพื่อป้องกัน **"กำแพง 15 นาที"** และสร้างแรงจูงใจให้กลับมาเล่นวันถัดไป (D1 Return):

| Tier | ระยะเวลาโต | ตัวอย่างพืช | บทบาทใน Gameplay |
|---|---|---|---|
| **Tier 1 — Quick Active** | `20–90 วิ` | Turnip (20 วิรอบแรก / 30 วิปกติ), Radish (45 วิ), Strawberry (90 วิ, เก็บซ้ำทุก 45 วิ) | สร้างความฟินต่อเนื่องใน 15 นาทีแรก ไม่ต้องรอจนเบื่อ |
| **Tier 2 — Mid-Session** | `2–12 นาที` | Wheat, Tomato, Pumpkin | ปลูกทิ้งไว้แล้วสลับไปตกปลา เก็บของป่า หรือเดินตลาด |
| **Tier 3 — Offline Specialty** | `1–4 ชม.` | Starfruit, Ancient Berry | ผลตอบแทนสูงสำหรับปลูกก่อนออกจากเกมเพื่อกลับมาเก็บ |

### 2.2 ยกเลิก Hard Stamina → ใช้ Well-Fed Buff + 3 Food Sinks
> เราตัดหลอด Stamina ที่บังคับให้ผู้เล่นหยุดเล่นทิ้งถาวร (ดู [[Dropped & Deferred Log]]) และเปลี่ยนมาใช้ระบบที่ให้รางวัลแทน:

1. **กินเอง (Well-Fed Buff นาน 10–15 นาที):** เดินไว +20%, โอกาสติด Gold/Giant Mutation +15%, แถบมินิเกมตกปลากว้างขึ้น
2. **Helper Daily Treats (Soft Sink):** ลูกจ้าง Pixel Helper จะไม่หยุดงานถ้าไม่จ่าย แต่ถ้าป้อนขนมจะเร่งความเร็วทำงาน **2x นาน 15 นาที**
3. **High-Margin Sales:** อาหาร/ของแปรรูปขายได้ **2.5–3x** ของวัตถุดิบ และสุ่มติด Daily Hot Item บ่อย

### 2.3 สมดุล 60/40 Semi-Automation
- **Passive (~60% รายได้ฐาน):** Sprinkler, เครื่องแปรรูป, Pixel Helpers, และ **Offline Earnings Cap 6 ชม. ฟรี (12 ชม. ด้วย Gamepass)** คำนวณครั้งเดียวตอน Login ใส่ `OfflineEarningsBox` (ดูวิธีคำนวณฝั่ง Server ใน [[03 - Technical Architecture]])
- **Active (Multiplier 2–2.5x + Jackpot):**
  - การเก็บเกี่ยวด้วยมือ หรือการที่เพื่อนมาช่วยรดน้ำเท่านั้น ที่มีโอกาสเกิด **Giant (`2×2`) / Golden / Rainbow Mutation**
  - เป็นช่องทางเดียวที่ได้ **Star Stamps (★)**

---

## 3. Dual-Layer Market & Co-op Systems

### 3.1 ตลาด 2 ชั้น (Zero-Scam & กันเซิร์ฟเวอร์เงียบ)
1. **Roadside Stall (หน้าบ้านผู้เล่น):**
   - ใช้สำหรับ Onboarding 30 วิแรก และขายให้ **NPC Shoppers** ตาม **Daily Demand** (เช่น *Berry Jam +40%*)
   - ทำให้ผู้เล่นที่อยู่ในเซิร์ฟคนน้อยหรือเล่นคนเดียวมีเศรษฐกิจหมุนได้ตลอดเวลา
2. **8 Market Stalls (กลาง Town Square):**
   - ผู้เล่นตั้งราคาได้ภายใน **Price Band 80%–180%** ของราคาฐาน
   - เก็บ **5% P2P Market Tax** เพื่อดึงเงินออกจากระบบ
   - ซื้อขายแบบ **Server Escrow Buyout ทันที** (ไม่ต้อง Trust-trade ป้องกัน Scam/Dupe 100%)
   - ให้โบนัส Cozy XP ทั้งฝั่งผู้ซื้อและผู้ขาย
   - *(หมายเหตุ: ตัด Global Auction House ออกถาวร และเลื่อน Direct Trade Lv.3 ไป Update 2 — ดู [[Dropped & Deferred Log]])*

### 3.2 Co-op ใน MVP
- **Neighbor Watering:** ช่วยรดน้ำแปลงเพื่อน (จำกัด **Daily Cap 10 ครั้ง/วัน** กัน Alt-account ปั๊มของ)
  - ผักเพื่อนโตไว **+20%** + โอกาสติด **Sparkling / Giant Crop**
  - ผู้ช่วยได้รับ **Star Stamps (★)** & **Friendship Points**
- **Shared Garden Gate:** แปลงคู่แฝดเปิดประตูเชื่อมสวนกันได้เมื่อเป็นเพื่อนกัน (ดู [[02 - World Map & 8-bit Art]])
- **Server Event — Harvest Train Rush (ทุก 30 นาที, นาน 3–5 นาที):**
  - ทุกคนในเซิร์ฟเวอร์ช่วยกันส่งสินค้าขึ้นขบวนรถไฟ รับรางวัลโบนัสตามสัดส่วนการมีส่วนร่วม

---

## 4. Anti-Inflation Cozy Economy

### สกุลเงิน (Currencies)
- **Gold Coins (`G`):** สกุลเงินหลัก คุมสเกลแบบ Cozy ไม่เฟ้อหลักล้านล้าน
  - **MVP (Tier 1–2):** `50 – 15,000 G`
  - **Update 2 (Tier 3):** ขยายถึง `50,000+ G`
- **Star Stamps (`★`):** โอนไม่ได้ ซื้อด้วย Robux ไม่ได้ — ได้จาก Daily Board Orders, Neighbor Watering และ Co-op Events เท่านั้น ใช้ปลดล็อกพิมพ์เขียวและสูตรหายาก

### Money Sinks (จุดระบายเงินออกจากระบบ)
1. เมล็ดพันธุ์ Rare และปุ๋ยเร่งคุณภาพ
2. **Helper Daily Treats** (เร่งลูกจ้าง 2x)
3. ค่าย้อมสีผ้าใบแผงร้าน / หลังคา / เฟอร์นิเจอร์
4. **ร้านเฟอร์นิเจอร์หมุนเวียนรายวัน** (Endless Cosmetic Sink)
5. **5% P2P Market Tax**
6. **Town Donation Board:** ร่วมบริจาค Gold เปิดบัฟแสงไฟพิเศษ/โบนัสทั้งเซิร์ฟเวอร์

---

## 🔗 เอกสารที่เกี่ยวข้อง
- [[00 - Home]]
- [[02 - World Map & 8-bit Art]] — พิกัด Roadside Stall, 8 Town Square Stalls และแม่น้ำตกปลา
- [[03 - Technical Architecture]] — Zero-Tick Growth, Atomic Escrow Mutex และ ProfileStore Schema
- [[ADR-001 Core Design Consensus (D1-D6)]] — เหตุผลเบื้องหลังการตัด Hard Stamina & Auction House
- [[Dropped & Deferred Log]] — รายละเอียด Cooking, Direct Trade, Shop Specialization ที่เลื่อนไป Update 1–2
