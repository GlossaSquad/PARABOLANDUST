# Parabolan Dust — Visual Categories & Prototype Spec

> **Status:** Locked (5/5 visual categories) on 2026-11-29.

## 1. Locked Visual Categories

| Category | Decision | Notes |
|---|---|---|
| **1. Biome** | **Everyday Life + Rusty Decay + Nature** | Ordinary spaces (offices, cabins, shops, alleys) blended with rust, stone, wood, water, fog/snow. |
| **2. Camera & Look** | **First-Person + Left/Right Pan** | Oversized pre-rendered room backdrop so the player can look slightly left/right to search for hidden items/pickups. |
| **3. Lighting** | **Mood-Matched per Room Type** | **Combat:** dark/harsh point or flashlight + red/amber accents. **Shop/Dialogue:** warm pools. **Secret/Surreal:** stark white or neon wireframe. |
| **4. Asset Pipeline** | **Pre-Rendered Rooms + 2D `OBJECT` Cutouts** | Fastest shipping pipeline: Blender pre-renders (low-poly decimated + pixelated/dithered) as wide 2D room backdrops, with 2D cutout characters/props layered in front. |
| **5. HUD / Tablet** | **Persistent Bottom-Center Tablet** | `maintablet2d_v1.png` always anchored bottom-center with green `$#>` terminal + `*` (positive), `@` (neutral/loot), `#` (negative/combat) action prefixes. |

## 2. Prototype Layout (`Frame 4` / `Frame 5` Reference)
- **Background Layer:** Wide pre-rendered PS1-style room (`~1920×720` or `1600×720` inside a `1280×720` viewport) that pans smoothly left/right with mouse or `A`/`D` / Arrow keys.
- **Interactive Layer:**
  - Center/offset **2D `OBJECT` cutout** (NPC, enemy, or focal prop) with subtle idle/bob.
  - **Edge Pickups/Items** tucked toward the left/right edges so panning reveals them.
- **Foreground Layer:** 3D held tablet (`Tablet3D.tscn`) anchored bottom-center with a **plain Unix-style terminal** (`consolab.ttf`, green `#40f259` + color-coded crucial info, zero UI clutter). Discovered commands/aliases/secret codes are **carved onto the back of the 3D tablet in Win95 font with a scratched effect**, viewable via `@flip`.
