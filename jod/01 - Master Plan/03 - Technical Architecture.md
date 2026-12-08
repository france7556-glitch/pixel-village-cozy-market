---
title: 03 - Technical Architecture
aliases:
  - Technical Architecture
  - 2D Engine
  - Engine Architecture
tags:
  - pixel-village
  - master-plan
  - tech
  - engine-2d
  - architecture
updated: 2026-12-08
status: approved
---

# ⚙️ 03 — Technical Architecture (Roblox True 2D Engine)

> เอกสารส่วนหนึ่งของแผนแม่บท [[00 - Home]] | อ้างอิงมติ **D1, D4, D5** จาก [[ADR-001 Core Design Consensus (D1-D6)]] และ Workflow จาก [[ADR-002 Language, Workflow & Second Brain]]

---

## 1. ภาพรวมสถาปัตยกรรม 2D Engine (`Pure ScreenGui`)

```mermaid
flowchart TB
    LDtk["LDtk Map Editor (80x64)"] -->|"Export Luau + 20 Chunks"| SharedData["ReplicatedStorage/Shared (Maps & Registries)"]
    SharedData --> Server["ServerScriptService (Authoritative Logic + ProfileStore)"]
    Server -->|"Delta Sync + Buffer 15-20Hz"| ClientNet["Client Network Layer"]
    ClientNet --> Engine2D["Engine2D (Renderer, Camera2D, ChunkManager, SpritePool, YSorter)"]
    Engine2D --> Layers["ScreenGui Layers: Ground -> Soil -> Shadow -> Y-Sorted Entities -> Weather -> DayNight/Glow -> HUD"]
```

### หลักการหลักของ 2D Engine
- **Pure `ScreenGui` 2D แท้ (`IgnoreGuiInset = true`, `Enum.ResamplerMode.Pixelated`):**
  - ปิด `Players.CharacterAutoLoads = false` ไม่โหลด 3D Character/Physics เพื่อลด Memory และเร่งเวลาโหลดเกม
  - ภาพ 8-bit คมกริบ 100% บนทุกความละเอียดหน้าจอ *(หมายเหตุ API: ใช้ `Enum.ResamplerMode.Pixelated` และบวก `GuiService:GetGuiInset()` ให้ Input ทุกตัวเมื่อ `IgnoreGuiInset = true`)*
- **Pre-baked Static Terrain Chunks:**
  - พื้น Overworld `80×64 Tiles` แบ่งเป็น **20 Chunks (`16×16 tiles` = `256×256 px`/chunk)**
  - บนหน้าจอ Render พื้นพร้อมกันเพียง **4–6 `ImageLabel`** เท่านั้น
- **Phase 0 Procedural Placeholder Strategy (Verified in Studio):**
  - รันทดสอบได้ทันทีโดยไม่ต้องรอ Asset Upload ด้วย `AssetService:CreateEditableImage` แบบ **2 Shared Atlases** (`1024×1024` West + `256×1024` East) เพื่อไม่เกินโควต้า `EditableImage` ของ Roblox + `16×24` Paper-Doll Sprites
  - ห่อด้วย `pcall` + Fallback เป็น Pixel-styled `Frame` Tileset หากสภาพแวดล้อมปิด `EditableImage` และออกแบบให้เสียบ `rbxassetid://` จริงแทนได้ทันที (ยืนยันแล้วใน Phase 0: **20/20 Chunks, 0 Fallbacks, ~30–78 visible sprites, 60 FPS**)
- **Object Pooling + Viewport Culling:**
  - Dynamic entities (พืช, เครื่องแปรรูป, เฟอร์นิเจอร์, ผู้เล่น, NPC) ดึงจาก Pool เฉพาะที่อยู่ในขอบเขตกล้อง (~200–350 `ImageLabel` รวมทั้งจอ = **60 FPS นิ่งบนมือถือ**)
  - **Entity Guardrail:** จำกัดไม่เกิน **50 Animated Entities / แปลง**
- **Y-Sorting:**
  - `ZIndex = math.floor(worldY * 10) + layerOffset`
- **Platform-Aware Virtual Zoom:**
  - **PC / Console / Tablet:** Virtual Height **`270 px`** (~17 tiles สูง)
  - **Mobile:** ซูมเข้าที่ **`180–192 px`** (ค่าเริ่มต้น Phase 0 = `184 px`, ~11–12 tiles สูง → 1 Tile ใหญ่ **~38–44 pt** กดด้วยนิ้วโป้งไม่พลาด)
  - เสริม **Smart Tap Magnetism** (`0.5 tile` snap), **Hold-to-Action Auto-Target**, และปุ่ม **8-bit Photo Mode** (ซ่อน HUD + Zoom Out + ขยาย Culling margin)

---

## 2. Server-Authoritative Networking & Anti-Exploit

| ระบบ | เทคนิคที่ใช้ | เป้าหมาย / Guardrail |
|---|---|---|
| **Player Movement Sync** | `UnreliableRemoteEvent` + Luau **`buffer`** (~10 bytes: `x, y, dir, animState`) @ **15–20 Hz** | Server ตรวจ Speed Cap & Tile Walkability จาก `OverworldSpring` → Broadcast แบบ Interest Management (**< 2 KB/s** สำหรับ 8 คน) → Client Interpolate **~70 ms** |
| **Zero-Tick Growth** | Server ไม่ส่ง Tick ทุกวิ — เก็บเฉพาะ `{ cropNumId, plantedAt, wateredUntil, mutationFlags }` ส่งเป็น Delta | Client คำนวณ Stage เองจาก `workspace:GetServerTimeNow()` และ Server ตรวจ Timestamp จริงตอนเก็บเกี่ยว |
| **Atomic Market & Actions** | **Per-Player Action Mutex** + Distance Check + Ownership Check + Rate Limit | Client ส่งได้เฉพาะ `(action, targetId, slotIdx, qty)` ห้ามส่งราคา/เงินเองเด็ดขาด ป้องกัน Dupe Exploit 100% |

---

## 3. Save Data (`ProfileStore`) & Future-Proof Schema

- ใช้ **ProfileStore** (Session Locking กัน Item Dupe ข้ามเซิร์ฟเวอร์) + `SchemaVersion` + `Migrations[v -> v+1]` + `Reconcile()`
- **Plot-Local Sparse Serialization:**
  - ทุกพิกัดในแปลงเก็บเป็น **`(localX, localY)`** สัมพัทธ์กับมุมซ้ายบนของแปลง (ขยายขอบ Overworld ในอนาคตเซฟไม่เลื่อน)
  - ใช้ **Immutable `uint16` Numeric Registry** (~8–12 bytes/ช่อง → แปลงเต็มกินเพียง **~3–15 KB** ห่างจากเพดาน DataStore 4 MB มหาศาล)

```luau
-- Profile Schema (v1) & Data-Driven Registry
export type PlayerProfile = {
    SchemaVersion: number,
    Currencies: { Gold: number, StarStamps: number },
    Appearance: { SkinHex: string, HairId: number, HairHex: string, OutfitId: number, HatId: number },
    Plot: {
        Tier: number,              -- 1 (10x10) | 2 (16x14) | 3 (Update 2 Backyard)
        HouseLevel: number,        -- 1..3
        Tiles: { [number]: { id: number, meta: number, ts: number } }, -- key = localY * 16 + localX
    },
    Inventory: { [number]: number }, -- uint16 ItemId -> count
    Stall: { Slots: { { itemId: number, qty: number, price: number, quality: number } } },
    Helpers: { { roleId: number, treatUntil: number } },
    Almanac: { [number]: number },   -- bitmask / discovered count
    WellFed: { buffId: number, expiresAt: number },
    Daily: { DayKey: number, NeighborWaterCount: number, CompletedOrders: { number } },
    LastLogoutTime: number,
}
```

---

## 4. Cross-Platform Controls (`Unified Input Abstraction`)

- **Mobile:** Floating Virtual Joystick (ซ้าย) + **Context Action Button** ปุ่มใหญ่เปลี่ยนไอคอนอัตโนมัติพร้อม **Hold-to-Action** (ขวา) + Direct Tap-to-Interact พร้อมกรอบไฮไลต์ + Hotbar 6–8 ช่องขนาดนิ้วโป้ง
- **PC:** `WASD`/Arrows เดิน 8 ทิศ, Mouse Hover ไฮไลต์ช่อง + Click/`E`/`Space` โต้ตอบ, `1–8`/Scroll เลือก Hotbar
- **Console:** Left Stick เดิน, `A` โต้ตอบ, `X` ใช้เครื่องมือ, `LB/RB` สลับ Hotbar, รองรับ `GuiService` navigation ครบทุกเมนู

---

## 5. โครงสร้างโปรเจกต์ (`d:\Robloxmap`)

```text
d:\Robloxmap\
├── AGENTS.md                       # กฎถาวรให้ AI ใช้ jod/ Second Brain
├── .agents/rules/obsidian-jod.md   # Rule trigger: always_on
├── default.project.json            # คอนฟิก Rojo มาตรฐาน
├── jod/                            # Obsidian Second Brain (Vault นี้)
├── assets/
│   ├── ldtk/overworld_spring.ldtk  # ไฟล์ต้นฉบับแมพ 80x64 (เมื่อเริ่มทำ Art จริง)
│   └── sprites/                    # 4–6 Atlas (<=1024x1024, 1-2px extruded padding)
└── src/
    ├── shared/                     # -> ReplicatedStorage/Shared
    │   ├── Config/                 # EngineConfig, Palette8Bit
    │   ├── Data/                   # Localization (TH/EN), Items, Crops, Machines, Fish, Helpers, Decor
    │   ├── Maps/                   # OverworldSpring (chunks, collision, plots, lanterns)
    │   ├── Net/                    # NetProtocol (buffer pack/unpack & remotes)
    │   └── Util/                   # GridMath, TimeUtil, Signal
    ├── server/                     # -> ServerScriptService/Server
    │   ├── Main.server.luau
    │   └── Services/               # PlotService, MovementService, WorldTimeService,
    │                               # DataService, FarmService, TycoonService, MarketService, EventService
    └── client/                     # -> StarterPlayerScripts/Client
        ├── Main.client.luau
        ├── Engine2D/               # Renderer2D, Camera2D, SpriteFactory, Lighting2D
        ├── Controllers/            # InputController, MovementController, InteractController, PhotoModeController
        └── UI/                     # HudController, Hotbar, MarketUI, AlmanacUI, MobileControls
```

---

## 6. แผนการตรวจสอบคุณภาพ (Verification Plan)

### Automated Tests & Static Checks (Luau / Lune / TestEZ)
- `GridMath` & Plot-Local round-trip serialization (224 ช่อง, ขนาดเซฟ < 20 KB)
- `Economy` & `MarketService`: Price Band `80–180%`, Tax `5%`, Atomic Escrow mutex (ยิงซื้อพร้อมกัน 2 requests ห้าม Dupe), สูตร Offline Cap `6h / 12h`
- `FarmService`: Timestamp growth, Active Mutation Bonus, Neighbor Watering Daily Cap (`10/วัน`)
- `Schema Migration`: โหลด Profile v1 → `Reconcile()` ฟิลด์ใหม่โดยข้อมูลเดิมไม่หาย

### Manual & Device Verification (Roblox Studio + Mobile)
1. **Phase 0 Gate (Pixel Crispness & Mobile Touch):** รันบน **Roblox Studio Device Emulator (iPhone SE / Android จอเล็ก)** และมือถือจริง → `ResampleMode.Pixelated` ไม่เบลอ, ไม่มี Texture Bleed, 1 Tile กดง่าย, **60 FPS นิ่ง** ที่ 8 ผู้เล่น + 250+ dynamic sprites
2. **60-Second Onboarding Test:** บัญชีใหม่เก็บ Turnip 3 ต้น → ขาย Roadside Stall → ปลดแปลงใหม่ → เห็น Town Square ใน 45–60 วิ
3. **Multiplayer Stress & Exploit Test:** Local Server 8 Clients ทดสอบ Friend-Proximity, Shared Gate, Neighbor Watering, ซื้อของข้ามแผงพร้อมกัน และตัดเน็ตระหว่างซื้อเพื่อเช็ก Session Locking
4. **Telemetry Check:** ยืนยัน Event 4 จุดหลักครบก่อน Soft Launch (ดู [[04 - Growth, Monetization & Roadmap]])

---

## 🔗 เอกสารที่เกี่ยวข้อง
- [[00 - Home]]
- [[02 - World Map & 8-bit Art]] — สเปก 20 Chunks, 16×16 Tile, Palette และ Lanterns
- [[ADR-001 Core Design Consensus (D1-D6)]] — เหตุผลเลือก Pure ScreenGui แทน 3D Camera
- [[ADR-002 Language, Workflow & Second Brain]] — การใช้ Hybrid Local `src/` + Studio MCP
- [[DevLog]] — บันทึกความคืบหน้าการสร้าง Phase 0
