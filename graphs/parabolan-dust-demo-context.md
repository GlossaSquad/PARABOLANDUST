# Parabolan Dust — Demo Context & Architecture Graphs

> Visual map of [AGENT_DEMO_MASTER_TRACKER.md](../docs/AGENT_DEMO_MASTER_TRACKER.md) for fast context reading by humans and agents.
> **Last Updated:** 2026-11-30

---

## 1. Spec Closure & Demo Milestone Pipeline

```mermaid
flowchart LR
    M1["M1: Visuals + 3D Tablet\n(SPEC: CLOSED | CODE: DONE)"]
    M2["M2: Terminal Syntax\n(SPEC: CLOSED | CODE: PARTIAL)"]
    M3["M3: Rooms + 3D Gen + Audio\n(SPEC: CLOSED | CODE: PARTIAL)"]
    M4["M4: 25 Items + Pickups\n(SPEC: CLOSED | CODE: NOT STARTED)"]
    M5["M5: 4 Enemies + Bosses\n(SPEC: CLOSED | CODE: NOT STARTED)"]
    M6["M6: Characters + Story + BSOD\n(SPEC: OPEN | CODE: NOT STARTED)"]

    M1 --> M2 --> M3 --> M4 --> M5 --> M6
```

---

## 2. Godot Scene & Terminal-Only Architecture

```mermaid
flowchart TD
    Main["Main.tscn (Control)"]
    BlackBG["BlackBG (Pillarboxes)"]
    BeatASCII["BeatAsciiLayer (4:3 BPM Visualizer)"]
    VPF["ViewportFrame (4:3 / 16:9)"]
    Room2D["RoomStage2D (Pan 2D Backdrop)"]
    Room3DCont["Room3DContainer (memory_pixelate shader)"]
    Room3D["RoomStage3D (Head-Turn + .glb Props)"]
    Tab3D["Tablet3D (Ctrl +/- Zoom, Alt @flip)"]
    TermVP["TerminalViewport"]
    TermUI["TerminalUI (Ctrl+Shift +/- Font)"]
    Parser["CommandParser (30-Char + @testroom/@sfx/@music)"]
    RunState["RunState (Autoload)"]
    Settings["Settings (Autoload)"]
    Audio["AudioManager (Autoload)"]
    GameDB["GameDB (Autoload)"]

    Main --> BlackBG
    Main --> BeatASCII
    Main --> VPF
    VPF --> Room2D
    VPF --> Room3DCont
    Room3DCont --> Room3D
    VPF --> Tab3D
    Tab3D --> TermVP
    TermVP --> TermUI
    TermUI --> Parser
    Parser --> RunState
    Parser --> Settings
    TermUI --> Audio
    BeatASCII --> Audio
    BeatASCII --> Settings
    RunState --> GameDB
    Settings --> VPF
```

---

## 3. Floor & Room Progression Flow (2 Floors × 6 Rooms)

```mermaid
flowchart LR
    R0["0: Spawn"]
    R1["1: Action 1\n(Fight / Dialog / Chest)"]
    R2["2: Action 2"]
    R3["3: Shop\n(5 Slots)"]
    R4["4: Action 3"]
    R5["5: Floor Boss"]
    Locked["50% Extra Locked Room\n(60% Chest / 40% Secret)"]
    Loop["10% Luck-Circle\n(Unlooted Pickups Only)"]

    R0 --> R1 --> R2 --> R3 --> R4 --> R5
    R1 -. "Key / Lockpick / Bomb" .-> Locked
    R2 -. "Key / Lockpick / Bomb" .-> Locked
    R3 -. "Rare Loop" .-> Loop
    Loop -. "Revisit" .-> R1
```

---

## 4. Core Data Model

```mermaid
erDiagram
    RUN_STATE ||--o{ ROOM_DATA : "pre-generates 6/floor"
    RUN_STATE ||--o{ ITEM_DATA : "holds by ASCII code"
    RUN_STATE ||--o{ PICKUP_DATA : "counts single-use"
    ROOM_DATA ||--o| ENEMY_DATA : "spawns encounter"
    ROOM_DATA ||--o{ CHARACTER_DATA : "indexes by scene_count"

    RUN_STATE {
        int hp
        int max_hp
        int base_atk
        int char_limit
        string end_turn_keyword
        int money
        int current_floor
        int current_room_idx
    }
    ROOM_DATA {
        int floor_index
        int room_index
        string room_type
        bool is_locked
        bool is_luck_circle
        bool completed
    }
    ITEM_DATA {
        string code_3_to_6_chars
        string category
    }
    PICKUP_DATA {
        string code_3_to_4_chars
        string type
    }
    ENEMY_DATA {
        string id
        string counter_rule
    }
    CHARACTER_DATA {
        string id
        int attitude_neg2_to_2
        int scene_count
    }
```

---

## 5. Quick File Index

| Area | File | Status |
|---|---|---|
| Master Agent Tracker | [AGENT_DEMO_MASTER_TRACKER.md](../docs/AGENT_DEMO_MASTER_TRACKER.md) | Active Hub |
| Visual Categories | [ParabolanDust_Visual_Categories_Spec.md](../docs/ParabolanDust_Visual_Categories_Spec.md) | `CLOSED` / `DONE` |
| Rooms & Shop | [ParabolanDust_Rooms_Grill_Me.md](../docs/ParabolanDust_Rooms_Grill_Me.md) | `CLOSED` / `PARTIAL` |
| Terminal Syntax | [ParabolanDust_Terminal_Syntax_Grill_Me.md](../docs/ParabolanDust_Terminal_Syntax_Grill_Me.md) | `OPEN` |
| Modular Specs | `docs/specs/{actions,items,pickups,enemies,characters,story,rooms,mechanics}.md` | Mixed (see Tracker) |
