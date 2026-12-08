---
trigger: always_on
description: Mandatory rule requiring all agents to read and continuously maintain the Obsidian Second Brain at d:\Robloxmap\jod\
---

# Mandatory Obsidian Second Brain Rule (`d:\Robloxmap\jod\`)

`d:\Robloxmap\jod\` is the **primary Obsidian Second Brain** for the project **"Pixel Village: Cozy Market [2D]"**.

## Required Workflow for Every Agent

1. **Always Read First:**
   - Before starting any work, writing code, or proposing a new plan, read `d:\Robloxmap\jod\00 - Home.md` and any relevant notes in `d:\Robloxmap\jod\`:
     - `01 - Master Plan/` (Systems, World/Art, Tech, Growth/Roadmap)
     - `02 - Decisions & Debates/` (ADRs such as `ADR-001`, `ADR-002`)
     - `03 - Dev Log/DevLog.md`
     - `04 - Cancelled & Deferred/Dropped & Deferred Log.md`
     - `05 - Ideas & Backlog/Future Ideas.md`

2. **Always Update After Changes:**
   - Whenever there is a **discussion, decision, plan change, completed task, or cancelled/deferred feature**, you MUST update the relevant notes in `d:\Robloxmap\jod\`:
     - **Decisions / Tradeoffs / Architecture choices** → `d:\Robloxmap\jod\02 - Decisions & Debates/` (update existing ADR or create a new `ADR-00X ...md`)
     - **Progress / Milestones / Shipped tasks** → `d:\Robloxmap\jod\03 - Dev Log\DevLog.md` and `d:\Robloxmap\jod\00 - Home.md`
     - **Cancelled, cut, or deferred features** → `d:\Robloxmap\jod\04 - Cancelled & Deferred\Dropped & Deferred Log.md` (include reason and replacement or target update)
     - **Master spec changes** → corresponding note in `d:\Robloxmap\jod\01 - Master Plan/`
     - **New unscheduled ideas** → `d:\Robloxmap\jod\05 - Ideas & Backlog\Future Ideas.md`

3. **Vault Formatting & Safety:**
   - **Never delete or modify `d:\Robloxmap\jod\.obsidian/`**.
   - Keep YAML frontmatter (`tags`, `updated`, `status`) up to date on every edited or created note.
   - Connect notes using Obsidian `[[Wikilinks]]`.
