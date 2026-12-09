# Parabolan Dust — Story & Character Relations Graph

> Visual map of locked story canon (Rounds 1–3 finalized 2026-12-09) from [story.md](../docs/specs/story.md) and [characters.md](../docs/specs/characters.md).

---

## 1. Family Allegory & Character Relations

```mermaid
flowchart TD
    Player["You (Game Tester — Did Nothing Awful)"] -->|"Wants to forget everything himself"| Dust["Parabolan Dust (Memory Eraser)"]
    Player -.->|"Subtle mirror (never revealed)"| Nyan["Nyanbert / Meowbert"]
    Nyan -->|"Quietly nudges to go outside"| Player
    Emma["Emma (Mom / Unkillable Boss)"] -->|"Leaves on rejection until Final Boss"| Player
    Emma -->|"Forcefully split"| Ed["Ed (Dad / Unified)"]
    Ed --> Arp["Arp (Soft, Scared, Defends Emma)"]
    Ed --> Gio["Gio (Restless, Blames Self, In Nowhere)"]
    Arp -->|"Secretly searches for"| Gio
    Gio -->|"Pities & avoids"| Arp
    Player -->|"Stays SILENT ~10-12s (speaking ruins it)"| Ed
    Phone["Flat Phone (Mom / Dad / Friend)"] -->|"Generic everyday calls + choice"| Player
```

---

## 2. Demo Narrative Progression & Ending

```mermaid
stateDiagram-v2
    [*] --> NowhereIntro : "Normal intro kept as-is (unreliable narrator)"
    NowhereIntro --> MeetNyanbert : "Tutorial + slab handoff"
    MeetNyanbert --> LoopPlay : "Explore rooms & hunt Parabolan Dust"
    LoopPlay --> FlatHub : "Stand up from PC into late-night flat"
    FlatHub --> LoopPlay : "Answer or decline calls (Mom / Dad / Friend)"
    LoopPlay --> SharedMeetup : "Arp & Gio meet (choices bait interference)"
    SharedMeetup --> RuinedSplit : "Player types/chooses -> they leave"
    SharedMeetup --> EdReunited : "Player stays SILENT ~10-12s -> merge into Ed"
    EdReunited --> EmmaBoss : "Hear Emma -> combat_urgent music -> confrontation"
    EmmaBoss --> RageQuitPC : "Lose a few times; she notices -> rage-quit PC"
    RageQuitPC --> ShakingDoor : "Stand up -> hear stomps/knocks -> door visibly shakes"
    ShakingDoor --> [*] : "END OF DEMO"
```

---

## 3. Character Quick Reference

| Character | Real-World Role | Core Tension | Key Demo Mechanic / Beat |
|---|---|---|---|
| **You (Tester)** | Player hiding at PC | Did nothing awful; just wants to forget everything | Normal Intro kept as-is; avoids parents |
| **Nyanbert / Meowbert** | You (subtle mirror) | Never revealed out loud; nudges you to go outside | Tutorial + shop purveyor |
| **Emma** | Mom | Plays weak; leaves on rejection until Final Boss | `combat_urgent` (`WHAT ARE YOUWAINTINFOOOOR.ogg`) + confrontation → unwinnable fight → **Rage-Quit → Shaking Door** |
| **Arp** | Dad (soft half) | Scared of Emma; never blames her | Sent to find you; secretly seeks Gio |
| **Gio** | Dad (active half) | Blames himself; hides in Nowhere | Runs from Emma; pities Arp |
| **Ed** | Dad (unified) | Whole again after remembering everything | Formed **only if you stay silent ~10–12s** at Arp + Gio's meetup |
| **Flat Callers** | Mom / Dad / Friend | Everyday real-world calls from outside | Ringing phone in `FlatHub3D` with generic phrases + reply/decline |
