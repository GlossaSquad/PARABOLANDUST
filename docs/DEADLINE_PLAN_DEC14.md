# Parabolan Dust — Demo Deadline Plan (Dec 4 → Dec 14, 2026)

> **Milestone 1 (Loop Lock):** Monday, **2026-12-07**  
> **Final Demo Deadline:** Monday, **2026-12-14**

---

## Phase 1: Playable End-to-End Loop (Fri Dec 4 → Mon Dec 7)
**Goal:** A player can launch the demo, play a full Ouroboros loop start-to-finish with zero dead ends, visit the Small Flat, and start Loop #2.

1. **Wire automatic loop transitions (Fri–Sat Dec 5)**
   - Connect Floor 2 Boss victory AND player defeat (`hp <= 0`) to automatically transition into `FlatHub3D` (setting `RunState.last_loop_outcome = "victory"` / `"defeat"`), then exiting the Flat's Front Door cleanly starts Loop #2.
   - Wire natural boss triggers (Floor 1 Boss = Door Boss or Rust Warden, Floor 2 Boss = Win95 BSOD / Pencil Boss / Motherly Figure) so players don't need `@boss` debug commands to see them.
2. **Core feel & QA pass #1 (Sat–Sun Dec 6)**
   - Apply all user fixes from `docs/QA_CHECKLIST_REVIEW.md`.
   - Hide Godot boot splash (`boot_splash/show_image=false` in `project.godot`).
   - Balance combat HP/ATK, Hunger/Thirst depletion rate, and Shop coin prices across a full 2-floor run.
3. **Monday Loop Lock (Mon Dec 7)**
   - Playtest 2 full consecutive loops (Boot → Intro → Menu → Floor 1 → Floor 2 → Boss → Flat → Loop 2) with zero crashes or softlocks.

---

## Phase 2: Polish, Custom Assets & Boss Depth (Tue Dec 8 → Fri Dec 11)
**Goal:** Make every signature moment memorable, tactile, and clip-worthy.

1. **Custom Audio Integration (Tue Dec 8)**
   - Drop in custom `boss_door.ogg` and `boss_pencil.ogg` themes.
   - Volume-level pass across all SFX/music tracks (`mainmenu`, `walktrhouht`, `waldkfr2`, `badhabit`, `onvergeofdeath`, `deception`, `Project_9`, `completewaste`).
2. **Visual & UI Polish (Wed–Thu Dec 9–10)**
   - Integrate Win95 UI kit + `2.png` Win95 logo into `Win95BsodDesktop.gd`.
   - Polish `FlatHub3D` with real 3D furniture props from `3d-models/` (fridge, desk, plant, bed, door) instead of greybox primitives.
   - Add 2D pixelated character/enemy cutouts in 3D rooms during Dialog & Combat.
3. **QA Pass #2 & Bug Freeze (Fri Dec 11)**
   - Fix edge cases in Pencil-on-Paper handwriting recognition, Win95 Minesweeper/Paint/Solitaire, FNF chart sync, and Tablet Back drawing.

---

## Phase 3: Export, Release & Social Ads (Sat Dec 12 → Mon Dec 14)
**Goal:** Ship a rock-solid Windows demo build and launch short-form promotion on TikTok, Instagram Reels, and X.

1. **Build & Package (Sat Dec 12)**
   - Export Windows release build (`.exe` + `.pck`), verify clean run on a fresh folder without editor dependencies.
   - Prepare itch.io / demo page screenshots, GIFs, and controls card.
2. **Viral Short-Form Ad Pack (Sun Dec 13)**
   - Create **TikTok / Instagram Reels** (15–30s vertical hook scripts + capture shot list):
     - *Hook 1:* "My boss fight literally BSOD'd my game into Windows 95 Minesweeper"
     - *Hook 2:* "This roguelike lets you run real Python/C++ & `sudo kill` enemies in the terminal"
     - *Hook 3:* "I had to talk a depressed door out of deleting itself (`rm -f /room/door`)"
     - *Hook 4:* "Boss stole my 3D tablet so I had to hand-write code with a pencil"
   - Create **X (Twitter)** announcement thread + GIF loop posts + devlog clips.
3. **Ship Day (Mon Dec 14)**
   - Final smoke test, publish demo build, and post Launch Day wave on TikTok, Instagram, and X.
