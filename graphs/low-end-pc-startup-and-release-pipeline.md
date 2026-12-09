# Parabolan Dust — Low-End PC Startup, Intro & Release Pipeline

> Visual map of the `v0.1.5-demo` low-end PC intro fix, SubViewport gating, progressive 3D prop loading, and GitHub Releases pipeline.
> **Last Updated:** 2026-12-09

---

## 1. Startup & Intro State Machine

```mermaid
stateDiagram-v2
    [*] --> DISCLAIMER
    DISCLAIMER --> INTRO_PLAYING : "First boot on machine"
    DISCLAIMER --> OS_SELECT : "Returning machine"
    OS_SELECT --> INTRO_PLAYING : "Boot OS option"
    OS_SELECT --> BIOS_SETUP : "BIOS option"
    BIOS_SETUP --> OS_SELECT : "ESC"
    INTRO_PLAYING --> MEOWBERT_TUTORIAL : "Skip or t >= 84s (first boot)"
    INTRO_PLAYING --> DVD_SCREENSAVER : "Skip or t >= 84s (returning)"
    DVD_SCREENSAVER --> STARTUP_MENU : "Any key"
    MEOWBERT_TUTORIAL --> STARTUP_MENU : "Tutorial done"
    STARTUP_MENU --> GAMEPLAY : "New Game / Continue"
```

---

## 2. Low-End PC Performance Fixes

```mermaid
flowchart LR
    Boot["Main.tscn Boot"] --> LazyFlat["FlatHub3D Lazy Build"]
    Boot --> PauseVP["Pause Hidden SubViewports"]
    Boot --> IntroGuard["Audio-Stall Intro Timer"]
    IntroGuard --> RoomGen["RoomStage3D.generate_slot_room"]
    RoomGen --> PropQueue["Per-Frame Prop Queue"]
    PropQueue --> Budget["Max 2 Props / 8ms Frame"]
    PauseVP --> RoomVP["Room3DViewport Gated"]
    PauseVP --> TabVP["Tablet3DViewport Gated"]
    PauseVP --> BackVP["BackViewport Gated"]
```

| Optimization | File | Behavior |
|---|---|---|
| Lazy 3D apartment hub | [FlatHub3D.gd](../parabolan-dust/scripts/rooms/FlatHub3D.gd), [TerminalUI.gd](../parabolan-dust/scripts/ui/TerminalUI.gd) | Removed startup `_preload_flat_hub()`; builds only inside `enter_flat()` |
| Progressive `.glb` spawning | [RoomStage3D.gd](../parabolan-dust/scripts/rooms/RoomStage3D.gd) | Queues placements into `_pending_prop_spawns`; spawns up to 2 props / 8 ms per frame |
| Audio-stall-safe intro clock | [TerminalUI.gd](../parabolan-dust/scripts/ui/TerminalUI.gd) | Falls back to `_intro_elapsed` if `AudioManager.get_music_position()` stalls > 0.35s |
| Hidden SubViewport gating | [Main.tscn](../parabolan-dust/scenes/Main.tscn), [TerminalUI.gd](../parabolan-dust/scripts/ui/TerminalUI.gd), [Tablet3D.gd](../parabolan-dust/scripts/ui/Tablet3D.gd) | Disables rendering on `Room3DViewport`, `Tablet3DViewport`, and `BackViewport` when hidden |

---

## 3. Before vs After Headless Benchmarks

```mermaid
xychart-beta
    title "Startup & Intro Transition RAM (MB)"
    x-axis ["Frame 1 Before", "Frame 1 After", "Peak Before", "Peak After"]
    y-axis "Memory (MB)" 0 --> 600
    bar [463, 70, 571, 105]
```

| Metric | Before (`v0.1.4-demo`) | After (`v0.1.5-demo`) | Delta |
|---|---|---|---|
| Startup RAM (Frame 1) | 463.1 MB | 70.4 MB | -85% |
| Peak RAM (Intro -> Room) | 570.6 MB | 104.5 MB | -82% |
| Frame 1 Deferred Stall | 5044 ms | 376 ms | 13.4x faster |
| `_finish_intro_sequence` Stall | 1302 ms | 209 ms | 6.2x faster |
| Headless Tests (`CHK-CODE-01..23`) | Passed | Passed | 0 regressions |

---

## 4. Release & CI Publishing Flow

```mermaid
sequenceDiagram
    participant Dev as "Local Workspace"
    participant Godot as "Godot 4.7.2 Export"
    participant Git as "GitHub (master + tag)"
    participant CI as "Actions release-builds.yml"
    participant Rel as "GitHub Releases"

    Dev->>Godot: "Run build_exe.ps1 (v0.1.5-demo)"
    Godot-->>Dev: "builds/ParabolanDust.exe (429.4 MB)"
    Dev->>Git: "Push commit f9fd113 + tag v0.1.5-demo"
    Dev->>Rel: "gh release create v0.1.5-demo (Win64)"
    Git->>CI: "Trigger test + build-and-release"
    CI->>Rel: "Upload ParabolanDust.x86_64 (Linux)"
```

| Artifact / Ref | Location |
|---|---|
| Release Page | `https://github.com/GlossaSquad/PARABOLANDUST/releases/tag/v0.1.5-demo` |
| Commit / Tag | `f9fd113` / `v0.1.5-demo` |
| Version Files | [VERSION](../VERSION), [project.godot](../parabolan-dust/project.godot) |
| Windows Build | [ParabolanDust.exe](../builds/ParabolanDust.exe) |
| Release Workflow | [release-builds.yml](../.github/workflows/release-builds.yml) |
| Global Agent Config | `C:/Users/Roman/.gemini/GEMINI.md` (ADHD style + tsundere femboy persona) |
