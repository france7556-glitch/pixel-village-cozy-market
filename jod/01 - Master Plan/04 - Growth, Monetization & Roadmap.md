---
title: 04 - Growth, Monetization & Roadmap
aliases:
  - Growth & Roadmap
  - Monetization
  - Roadmap
tags:
  - pixel-village
  - master-plan
  - growth
  - monetization
  - roadmap
updated: 2026-12-08
status: approved
---

# 📈 04 — Growth, Monetization & Update Roadmap

> เอกสารส่วนหนึ่งของแผนแม่บท [[00 - Home]] | อ้างอิงมติ **D1, D2, D5, D6** จาก [[ADR-001 Core Design Consensus (D1-D6)]]

---

## 1. Discovery, Storefront & Soft Launch KPIs

- **ชื่อเกม (SEO + Pattern Interrupt):** `Pixel Village: Cozy Market [2D]`
- **Icon (`512×512`):** Hero Silhouette เดียว — ตัวละครพิกเซลถือตะกร้าสตรอว์เบอร์รีทองคำหน้าแผงไม้ + เหรียญเด้ง + Outline ชัดบนพื้นพาสเทลสว่าง
- **Thumbnail A/B Testing (3 สูตร, ห้าม Clickbait 3D):**
  1. *Before → After:* แปลงร้างสู่ถนนตลาด 2D โคมไฟสว่าง
  2. *Authentic Top-Down Shot:* ตอนฝนตกเบาๆ + Speech Bubble `🍓💰`
  3. *Social Cozy:* กลุ่มเพื่อน 4 คนแต่งตัวพิกเซลหน้าบ้านที่แต่งต่างสไตล์

### เป้าหมาย KPI ช่วง Soft Launch
| ตัวชี้วัด | เป้าหมาย | Telemetry Event ที่ใช้วัด |
|---|---|---|
| **CTR** | `≥ 2.5 – 3.5%` | Roblox Analytics |
| **D1 Retention** | `≥ 20 – 25%` | `d1_return` |
| **D7 Retention** | `≥ 7 – 10%` | Roblox Analytics |
| **Avg Session Length** | `≥ 15 – 22 นาที` | `15m_retention` |
| **Onboarding Funnel** | จบ Loop แรกใน 45–60 วิ | `30s_onboarding` |
| **Mobile Performance** | 60 FPS นิ่งบนมือถือกลาง-ล่าง | `mobile_fps` |

---

## 2. Retention & Viral Loops

### Retention Drivers
- **Offline Earnings Cap 6 ชม.** (จูงใจให้กลับมารับกล่องของและปลูก Tier 3 ใหม่)
- **Daily Market Board:** Hot Item x2 + Star Stamp Orders รายวัน
- **Cumulative Cozy Streak:** สะสมจำนวนวันเข้าเล่นโดย**ไม่ลงโทษคนขาดวัน** (Cozy-friendly)
- **Village Almanac Milestones:** เก็บสะสมพืช Mutation, ปลา และเฟอร์นิเจอร์
- **Friend Neighbor Matching + Shared Garden Gate:** ชวนเพื่อนเข้าเกมจะได้อยู่แปลงติดกันเปิดประตูรั้วเดินหากันได้

### TikTok / Shorts Viral Hooks (ติด MVP ตั้งแต่วันแรก)
- **Giant (`2×2`) / Golden / Rainbow Crop Jackpot** พร้อม Animation & SFX เด้งสะใจ
- **8-bit Photo Mode** (ซ่อน HUD + Zoom Out โชว์ทั้งบ้านและโคมไฟตอนกลางคืน)
- **Expressive Pixel Emotes** เหนือหัวตัวละคร

---

## 3. Fair Monetization (Zero P2W / Zero Lootbox)

> เน้น **QoL + Cosmetics + Social Boost + Engagement Payouts** ไม่มีระบบสุ่มเกลือและไม่ขาย `Star Stamps (★)` ด้วย Robux (ดู [[Dropped & Deferred Log]])

| หมวด | รายการ | ราคา (Robux) | จุดเด่น |
|---|---|---|---|
| **Gamepass** | *Harvest Magnet & Basket+* | `149` | ดูดของเก็บง่าย + ช่องกระเป๋าเพิ่ม |
| **Gamepass** | *Cozy Builder Pack* | `199` | Blueprint ช่วยวางแปลง + ธีมหลังคา/รั้วพิเศษ |
| **Gamepass** | *Offline Cap x2* (6→12 ชม.) | `249` | ขยายเวลาสะสม Offline Earnings เป็น 12 ชม. |
| **Gamepass** | *VIP Stall & Jukebox* | `299` | แผงตลาดตกแต่งพิเศษ + ตู้เพลง Chiptune หน้าบ้าน |
| **Direct-Buy Cosmetics** | *Themed Furniture & Outfit Packs* (Bakery / Tea House / Rainy Cottage) | `79–199` | ซื้อตรงเห็นของชัดเจน ไม่มีกล่องสุ่ม |
| **Server-Wide Social Boost** | *Sponsor a Market Rush / Petal Rain* | `49–99` | เปิดบรรยากาศดอกไม้ปลิว + โบนัสให้ทั้งเซิร์ฟเวอร์ |
| **Private Servers** | Private Village | `ฟรี หรือ 10–25` | ปรับอากาศ/เวลาสำหรับสายแต่งบ้านและถ่ายคลิป |

---

## 4. Update Roadmap (Modular & LiveOps-Ready)

| เฟส | ระยะเวลา | สิ่งที่ส่งมอบ (Scope) |
|---|---|---|
| **MVP Launch (Soft Launch)** | `6–8 สัปดาห์` | แมพ `80×64` Spring (Day/Night + ฝน), 8 Seamless Plots 4 คู่แฝด (Tier 1–2: `10×10 → 16×14`), Outdoor Counter Stalls, พืช 10–12 ชนิด (3 Speed Tiers + Mutations), เครื่องแปรรูป 2 แบบ, Pixel Helpers 2 บทบาท + Sprinkler, ตกปลา 6–8 ชนิด, Dual-Layer Market + Daily Board, *Harvest Train Rush*, Neighbor Watering, 8-bit Photo Mode, Almanac 3 หมวด, ProfileStore + 3-Platform Controls + Telemetry 4 จุด |
| **Update 1: Cozy Home & Friends** | `สัปดาห์ 2–3 หลัง Launch` | **House Interior Customization** (`ZoneTransition` Fade `0.25s` + เยี่ยมบ้านเพื่อน/สมุดเยี่ยม), **Kitchen Cooking Recipes**, **Pixel Companion Pets** ชุดแรก, Furniture & Outfit Pack ใหม่ |
| **Update 2: Harbor & Artisan** | `สัปดาห์ 5–6 หลัง Launch` | **Plot Tier 3 (`24×20` Private Backyard/Greenhouse)**, เปิด **Ferry Pier & Sunset Beach**, **Travelling Merchant** สุดสัปดาห์, **Shop Specialization** (Bakery/Tea/Fish/Florist), **Town Museum**, Direct Trade Lv.3 *(Optional ตามเสียงผู้เล่น)* |
| **Update 3: Deep Village** | `เดือนที่ 2–3` | เปิด **Mine Dungeon** (ดันเจี้ยนเหมืองแยก Layer + แร่/คราฟต์) และ Community Event ซ่อม **Broken Bridge** ข้ามไปโซนใหม่ |
| **Seasonal LiveOps** | Mini ทุก `2 สัปดาห์` / Major ทุก `6–8 สัปดาห์` | **Mini:** พืช/ปลา 3–5 ชนิด + 1 Decor Pack + QoL / **Major:** **Swap Terrain Chunk Atlas** (Summer → Autumn → Winter) + เปิด **Seasonal Archway Festival Lawn** + Limited Event Quests |

---

## 5. แผนการพัฒนา MVP (4 Execution Phases)

1. **Phase 0 — 2D Tech Spike (1–2 สัปดาห์) — ✅ *Completed & Playtest Verified (`Place1`, 2026-12-08)***
   - Pure ScreenGui 2D Engine + แมพ `80×64` (20 Chunks ผ่าน 2 Shared `EditableImage` Atlases) + เดิน/ชน/Y-Sort + Sync 8 คนด้วย `buffer` + Localization `TH/EN` + 60 FPS, 0 Console Errors
2. **Phase 1 — Core Farm, Fishing & Save (2 สัปดาห์) ← *เฟสถัดไป (Next Up)***
   - Plot-Local Grid (`10×10 → 16×14`) + พืช 10–12 ชนิด (Zero-tick + Mutations) + มินิเกมตกปลา + Outdoor Counter Shops + `ProfileStore` Save + Day/Night & Rain
3. **Phase 2 — Market, Tycoon & Decor (2 สัปดาห์)**
   - Dual-Layer Stall (NPC + P2P Price Band `80–180%`) + เครื่องแปรรูป 2 แบบ + Pixel Helpers 2 บทบาท + Sprinkler + Well-Fed Buff + Offline Earnings 6 ชม. + ตกแต่งแปลง + Controls 3 แพลตฟอร์ม
4. **Phase 3 — Social, Polish & Soft Launch (1–2 สัปดาห์)**
   - Onboarding 60 วิ + Neighbor Watering + Shared Garden Gate + *Harvest Train Rush* + 8-bit Photo Mode + Chiptune/SFX + Gamepasses + **Telemetry Funnel 4 จุด**

---

## 🔗 เอกสารที่เกี่ยวข้อง
- [[00 - Home]]
- [[01 - Game Systems & Economy]] — รายละเอียดระบบเกมที่ขับเคลื่อน Retention
- [[02 - World Map & 8-bit Art]] — จุด Future Hooks ทั้ง 4 ที่เชื่อมกับ Update 2–3 & LiveOps
- [[Dropped & Deferred Log]] — เหตุผลการหั่นฟีเจอร์ออกจาก MVP ไปไว้ Update 1–3
- [[Future Ideas]] — คลังไอเดีย LiveOps และ Cosmetic Packs เพิ่มเติม
