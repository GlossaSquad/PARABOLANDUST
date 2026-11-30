# Parabolan Dust — Audio, SFX Placeholders & 4:3 Beat Visualizer

> Source: [AudioManager.gd](../parabolan-dust/autoload/AudioManager.gd), [default_bus_layout.tres](../parabolan-dust/default_bus_layout.tres), [BeatAsciiBorder.gd](../parabolan-dust/scripts/ui/BeatAsciiBorder.gd)
> **Last Updated:** 2026-11-30

```mermaid
flowchart LR
  subgraph Buses["AudioServer Buses"]
    M["Master"]
    MB["Music (-4 dB, Crossfade A/B)"]
    SB["SFX (0 dB, 6x Polyphony)"]
    MB --> M
    SB --> M
  end

  subgraph Clock["Latency-Compensated BPM Clock"]
    POS["playback_pos + time_since_mix - output_latency"]
    SIG["beat_hit(beat_index, bpm)"]
    POS --> SIG
  end

  subgraph Vis["BeatAsciiLayer (4:3 Only)"]
    BURST["Random ASCII Bursts (@ # $ % * +)"]
    WAVE["Downbeat Scanline (= / : ~) every 4th beat"]
    DECAY["Glyph Decay (. : - + * #)"]
    SIG --> BURST --> DECAY
    SIG --> WAVE --> DECAY
  end

  MB --> Clock
```

| Category | Wired Clips (`res://assets/audio/`) | Placeholder Hooks (`""` in `SFX_CLIPS`) |
| --- | --- | --- |
| **Music (`13` tracks)** | `mainmenu`, `mainmenuplain`, `intro`, `walktrhouht`, `waldkfr2`, `FirstEncounter`, `rebel`, `uponyour unglyheir`, `WHAT ARE YOUWAINTINFOOOOR`, `nyanbert`, `duo of literacy`, `duo of loneliness`, `sorry` | — |
| **Combat SFX** | `attack` (`goodoneshot`), `attack_crit`/`attack_pipe` (`NICCCCCCCCESHOT`), `take_damage` (`skillisue`) | `defend_block`, `enemy_death`, `player_death`, `bsod_crash` |
| **Items & Doors** | `item_attained`/`pickup` (`item_attained`), `item_shiny`/`chest_open` (`oohhhhshiine`), `door_open`/`room_enter`/`boss_door_wake` (`doorssss`) | `heal_med`, `bomb_explode`, `shop_buy`, `door_locked` |
| **UI & Voices** | `bad_command`/`over_limit` (`skillisue`), `voice_duo_1`, `voice_duo_2`, `voice_nyanbert` | `key_type`, `key_enter`, `tablet_flip`, `tablet_zoom` |
