# Parabolan Dust — Liminal 3D Room Connectivity Graph

> Source: [RoomConnectivityGraph.gd](../parabolan-dust/scripts/systems/RoomConnectivityGraph.gd), [RoomStage3D.gd](../parabolan-dust/scripts/rooms/RoomStage3D.gd), [memory_pixelate.gdshader](../parabolan-dust/assets/shaders/memory_pixelate.gdshader)
> **Last Updated:** 2026-11-30

```mermaid
flowchart LR
  subgraph Themes["5 Liminal Themes (8 Distinct Textures)"]
    T_OFF["liminal_office (beige_wall + anti_skid)"]
    T_COR["tiled_corridor (blue_plaster + blue_tiles)"]
    T_SHP["overgrown_shop (black_planks + concrete)"]
    T_BNK["brick_bunker (brick_4 + concrete)"]
    T_BSD["bsod_closet (asbestos_02 + anti_skid)"]
  end

  subgraph Zones["5 Architectural Zones"]
    Z_CEIL["Ceiling (fluorescent_lights)"]
    Z_DESK["Desk/Table + Tucked Chair"]
    Z_TOP["Tabletop Sockets (0.55m / 0.79m)"]
    Z_WALL["Wall-Flush (shelves, clock, payphone)"]
    Z_NAT["Corner Nature (wall-clip allowed)"]
  end

  subgraph Causal["Causal Storytelling Rules"]
    C_WET["WetFloorSign_01"] -->|"spawns nearby"| D_WET["Water Puddle + moss_01"]
    C_BRL["Barrel_01"] -->|"spawns nearby"| D_OIL["Oil Slick + can_rusted / crowbar"]
  end

  Themes --> Zones
  Zones -->|"memory_load (0.25..0.95)"| SH["memory_pixelate.gdshader (360x270)"]
  Causal --> SH
```

| Theme Alias | `theme_id` | Center Anchor | Wall / Floor Textures |
| --- | --- | --- | --- |
| `office` | `liminal_office` | `metal_office_desk` + `SchoolChair_01` | `beige_wall_001.jpg` / `anti_skid_tiles.jpg` |
| `storage` | `tiled_corridor` | `WoodenTable_01` + `WoodenChair_01` | `blue_plaster_weathered.jpg` / `blue_floor_tiles_01.jpg` |
| `shop` | `overgrown_shop` | `WoodenTable_01` + `WoodenChair_01` | `black_painted_planks.jpg` / `anti_slip_concrete.jpg` |
| `bunker` | `brick_bunker` | `metal_office_desk` + `SchoolChair_01` | `brick_4.jpg` / `anti_slip_concrete.jpg` |
| `bsod` | `bsod_closet` | `metal_office_desk` + `SchoolChair_01` | `asbestos_sheet_02.jpg` / `anti_skid_tiles.jpg` |
