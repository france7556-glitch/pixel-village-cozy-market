# 🏡 Pixel Village: Cozy Market [2D]

เกม Roblox แนว **Cozy 16-bit Top-Down 2D แท้** (Pure `ScreenGui` + `Enum.ResamplerMode.Pixelated`, `Players.CharacterAutoLoads = false`) สไตล์ **Stardew Valley (M1 Classic Stardew Morning)** ผสม **Kairosoft Pocket-Harvest Pixel UI** — รองรับ **ไทย (`TH`) + อังกฤษ (`EN`)**

---

## 📁 โครงสร้างโปรเจกต์ (Repository Structure)

| โฟลเดอร์ / ไฟล์ | หน้าที่ |
|---|---|
| `src/` | โค้ด Luau (`--!strict`) ต้นฉบับทั้งหมด (`shared/`, `server/`, `client/`) |
| `default.project.json` | โครงสร้าง Rojo / Roblox Studio mapping |
| `jod/` | **Obsidian Second Brain (Single Source of Truth)** — แผนแม่บท, ADRs (`ADR-001`–`ADR-004`), DevLog, ของที่ยกเลิก และไอเดีย |
| `pixelcore-lab/` | โรงงานผลิต Pixel Art WebGL2 (`M1 Stardew Overworld Baker`, Asset Pack, 5 Style Mockups) |
| `.agents/` & `AGENTS.md` | กฎและ Skill (`pixelcore` v0.2.0 + กฎ Obsidian Second Brain) สำหรับ AI Agent |

---

## 🚀 วิธีเริ่มทำงานร่วมกัน (Team Collaboration Quick Start)

### 1. Clone โปรเจกต์
```bash
git clone https://github.com/france7556-glitch/pixel-village-cozy-market.git
cd pixel-village-cozy-market
```

### 2. เปิดสมองสำรองใน Obsidian (`jod/`)
- เปิด Obsidian → **Open folder as vault** → เลือกโฟลเดอร์ `jod/`
- เริ่มอ่านที่ `00 - Home.md` และ `02 - Decisions & Debates/` ก่อนเริ่มฟีเจอร์ใหม่เสมอ
- ทุกครั้งที่มีการตัดสินใจหรือทำงานเสร็จ ให้อัปเดต `DevLog.md` / `ADR` แล้ว `git commit` + `git push` ด้วยกัน

### 3. แนวทาง Git สำหรับ 2 คน (ไม่ให้ไฟล์ชนกัน)
```bash
# ก่อนเริ่มทำงานทุกครั้ง: ดึงโค้ดล่าสุดก่อน
git pull origin main

# แยก branch เวลาทำฟีเจอร์ใหม่ (เช่น phase1-farming, phase1-fishing)
git checkout -b feat/phase1-farming

# ทำงานเสร็จแล้ว commit + push
git add .
git commit -m "feat: add crop planting and watering"
git push -u origin feat/phase1-farming
```

### 4. เรนเดอร์งานภาพด้วย `pixelcore` (ถ้ามีการแก้ไขแมพ/Asset)
- ต้องใช้ **Node.js ≥ 22** และ **Google Chrome**
- บน Windows (AMD/NVIDIA) แนะนำให้ส่ง `--gpu gl`:
```powershell
cd pixelcore-lab
$env:CHROME='C:\Program Files\Google\Chrome\Application\chrome.exe'
node ..\.agents\skills\pixelcore\scripts\shot.mjs "bake-overworld-m1.html?part=west" --out shots/world_m1_west.png --scale 1 --viewport 1024x1024 --gpu gl --strict
```

---

## 🎨 Roblox Cloud Assets ที่อัปโหลดแล้ว (M1 Classic Stardew Morning)

- **Cloud Place:** `ฟาร์มพิกเซล` (`placeId: 98744625985874`)
- **`world_m1_west.png` (`1024×1024`):** `rbxassetid://118561475550914`
- **`world_m1_east.png` (`256×1024`):** `rbxassetid://139304438311743`
- **`turnip_m1.png` (`24×24`, Alpha):** `rbxassetid://136926935699994`
- **`lantern_glow_m1.png` (`64×64`, Alpha):** `rbxassetid://90456802456627`
