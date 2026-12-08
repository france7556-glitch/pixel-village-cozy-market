---
description: Permanent workspace instructions for Pixel Village: Cozy Market [2D] — enforces using d:\Robloxmap\jod\ as the project's Obsidian Second Brain.
---

# Project Rules: Pixel Village: Cozy Market [2D]

## 1. Obsidian Second Brain (`d:\Robloxmap\jod\`) — Mandatory Policy

The folder `d:\Robloxmap\jod\` is the **official Obsidian Second Brain (Single Source of Truth)** for this project's design, architecture, decisions, progress, cancelled/deferred features, and backlog.

Every AI agent working in this workspace MUST follow these rules without exception:

1. **Read Before Acting (อ่านก่อนทำเสมอ):**
   - Before planning, designing, refactoring, or starting any new task, **read `d:\Robloxmap\jod\00 - Home.md` first**, along with any relevant notes in `jod/01 - Master Plan/`, `jod/02 - Decisions & Debates/`, and `jod/04 - Cancelled & Deferred/`.
   - Never contradict an accepted ADR (`ADR-001`, `ADR-002`, etc.) or re-introduce a permanently cancelled feature without explicit user approval.

2. **Record Every Discussion, Decision, Plan, Milestone, and Scope Change (อัปเดตทุกครั้งที่เกิดการเปลี่ยนแปลง):**
   - **New design decision or rule change:** Update or add an ADR in `d:\Robloxmap\jod\02 - Decisions & Debates\`.
   - **Master plan or architecture updates:** Keep the corresponding file in `d:\Robloxmap\jod\01 - Master Plan\` in sync.
   - **Completed work, milestones, or meaningful sessions:** Append/prepend an entry to `d:\Robloxmap\jod\03 - Dev Log\DevLog.md` and update the current status/checklist in `d:\Robloxmap\jod\00 - Home.md`.
   - **Cancelled, cut, or deferred features:** Immediately log the item, date, reason, and replacement/target update in `d:\Robloxmap\jod\04 - Cancelled & Deferred\Dropped & Deferred Log.md`.
   - **New ideas or backlog items:** Capture them in `d:\Robloxmap\jod\05 - Ideas & Backlog\Future Ideas.md`.

3. **Obsidian Vault Hygiene (รักษามาตรฐาน Vault):**
   - **NEVER delete or corrupt `d:\Robloxmap\jod\.obsidian\`**.
   - Every note in `jod/` MUST include YAML frontmatter with at least `tags`, `updated` (`YYYY-MM-DD`), and `status`.
   - Use Obsidian `[[Wikilinks]]` to connect related notes cleanly.

## 2. Core Project Guardrails (Quick Reference)

- **True 2D Engine:** Pure `ScreenGui` (`Enum.ResamplerMode.Pixelated`, `Players.CharacterAutoLoads = false`). Pack procedural `EditableImage` chunks into shared atlases (2-atlas pattern) to stay within Roblox quotas. No 3D characters on the overworld map.
- **Bilingual Support:** Always support both **Thai (`TH`) and English (`EN`)** via `src/shared/Data/Localization.luau`.
- **Hybrid Workflow:** Keep authoritative Luau source files (`--!strict`) in `d:\Robloxmap\src\` (with `default.project.json`) before syncing to Roblox Studio (`Place1`) via MCP.
