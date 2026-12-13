# Additional Slides to Add for Lab 18 Defense

Based on `docs/Лабораторна робота 18 2026.md` vs `docs/ParabolanDust_Lab18_Presentation.pptx` (currently 14 slides), here are the **5 slides to add** so every Lab 18 requirement (BA/UI-UX artifacts from Labs 1–17, PM/QA/Closure metrics from Labs 14–17, and Sprint 1–6 engineering/CI/CD evidence) is covered:

1. **Slide A (after Slide 3) — BA Artifacts: Vision & Scope, User Stories, BPMN**
2. **Slide B (after Slide 4) — UI/UX Research & Design System (Wireframes, Moodboard, Visual Categories)**
3. **Slide C (after Slide 8) — PM Metrics & Lab 17 Closure (Kanban, Sprints 1–6, Budget/Risks)**
4. **Slide D (after Slide 11) — QA, Testing & CI/CD Evidence (Labs 14–16)**
5. **Slide E (after Slide 12) — Sprint 1–6 Engineering Deliverables & Technical Handover**

---

## Slide A — BA Artifacts: Vision & Scope, User Stories, BPMN

**Terminal header:** `cat ba_artifacts_labs1_17.md`
**Title:** Business Analysis Artifacts (Labs 1–17)

- **Vision & Scope:** 3D terminal-driven psychological roguelike (`v0.1.6-demo`) blending plain-word + Unix-style commands with handheld 3D tablet exploration (`docs/ParabolanDust_Main_Document.md`).
- **Requirements & NFRs:** Functional & non-functional backlog documented in Confluence (`jira/confluence/01-Requirements.md`, `02-Nonfunctional-Use-Cases.md`, `05-NFR-Workshop.md`, `06-NFR-Backlog.md`).
- **User Stories & Use Cases:** Boot & Intro, Room Navigation (`look`, `open`/`go`, `search`), Piped Combat (`$foc | $atk`), Chest Looting (`take`/`loot`), Shop & Dialog (`#talk`, `#reply`), and Meta-Bosses.
- **Process Flow (BPMN):** Boot → Tutorial (`Meowbert`) → Floor Exploration (Fight / Chest / Shop / Dialog / Event) → Floor Boss → `FlatHub3D` → Ouroboros Loop #2.

---

## Slide B — UI/UX Research & Design System

**Terminal header:** `ls docs/specs/ ui_ux_design/`
**Title:** UI/UX Design, Wireframes & Visual Direction

- **Visual Categories:** Low-memory PS1/CRT pixelation shader (`memory_pixelate.gdshader`), 2D billboarded sprites in 3D rooms (`RoomBillboard2D`), and Win95 / paper-and-pencil meta-overlays (`docs/ParabolanDust_Visual_Categories_Spec.md`).
- **Moodboard & Emotional Canvas:** Liminal rusted office / apartment nostalgia, rising tension on low HP (red screen vignette + terminal shake), and tactile 3D tablet flip (`@flip`).
- **Design Prototypes & Specs:**
  - Terminal syntax & prompt modes (`*>`, `$>`, `#>`, `@>`) — `docs/ParabolanDust_Terminal_Syntax_Grill_Me.md`
  - Room & item visual sheets — `docs/specs/items_visual_sheet.md`, `docs/specs/rooms.md`
  - UX flows & audits — `docs/FLOW_AUDIT.md`, `docs/EMOTIONAL_CANVAS.md`
- **Accessibility / Ergonomics:** Context-sensitive plain-word aliases (`go`, `take`, `heal`, `check`) alongside piped shell syntax (`|`) so non-CLI players aren't blocked.

---

## Slide C — PM Metrics, Sprints 1–6 & Lab 17 Closure

**Terminal header:** `jira --board GLOS --closure lab17`
**Title:** Project Management & Lab 17 Closure Pack

- **Board & Tracking:** Jira Kanban board (`GLOS`) + Confluence Space (`DoW` & Changelogs `07`–`11`) + Google Sheets Organizer (`jira/README.md`).
- **Delivery Cadence:** 6 Sprints across Labs 1–17, tracked via `jira/WORK_PLAN.md`, `jira/Jira.csv`, and `jira/lab17/`.
- **Checkpoints & Closure (Labs 14–17):**
  - Lab 14–16 checkpoint workbooks & budget/metrics charts (`jira/outputs/ParabolanDust_Checkpoints_14_15_16.zip`).
  - Lab 17 Project Closure Pack & Trello/Jira sync (`jira/lab17/trello.md`, `jira/lab17/Лабораторна робота 17_2026 (частина 1).docx`).
- **Plan vs. Fact & Risk Mitigation:** Cut oversized scope into `v0.1.6-demo` (`docs/specs/cut_for_demo_ideas.md`), locked Code Freeze before Lab 18, and automated builds to eliminate manual packaging errors.

---

## Slide D — QA, Testing & CI/CD Evidence (Labs 14–16)

**Terminal header:** `./test_linux.sh && gh workflow list`
**Title:** Quality Assurance & Automated CI/CD

- **Automated Consistency Suite:** `parabolan-dust/tests/test_consistency.gd` runs headless in Godot 4.7 (`CHK-CODE-01..33`), verifying items, enemies, sprites, room connectivity, and command parsing.
- **QA Artifacts:** Test Plan, Test Cases, QA Checklist, and Test Logs (`jira/confluence/03-QA-Testing.md`, `12-Test-Logs-2026-12-11.md`, `docs/QA_CHECKLIST_REVIEW.md`).
- **CI/CD Pipelines (`.github/workflows/`):**
  - `ci-godot.yml` — runs headless Godot consistency checks on push/PR.
  - `release-builds.yml` — builds and packages Windows (`ParabolanDust.exe`) and Linux (`ParabolanDust-Linux.tar.gz`) release binaries automatically.

---

## Slide E — Sprint 1–6 Engineering Deliverables & Handover

**Terminal header:** `git log --oneline --graph -n 10`
**Title:** Sprint 1–6 Deliverables & Technical Handover

- **Sprint 1–2 (Core Loop & Parser):** `CommandParser.gd`, `GameplayLoop.gd`, `RunState.gd`, `GameDB.gd` (items, pickups, enemies, status effects).
- **Sprint 3–4 (3D World & Slot System):** `RoomStage3D.gd`, `RoomBillboard2D.gd`, `PropPlacementGenerator.gd`, `RoomSlotFiller.gd`, `FlatHub3D.gd`.
- **Sprint 5–6 (Meta-Bosses, Audio & Polish):** `Win95BsodDesktop.gd`, `DoorBossChase.gd`, `PencilPaperBoss.gd`, `FnfRhythmBattle.gd`, `AudioManager.gd`.
- **Technical Handover:** Clean `main` branch, zero secrets in repo, `README.md` quick-start (`play_demo.bat` / `./play_linux.sh`), `docs/`, `graphs/`, and GitHub Release binaries.
