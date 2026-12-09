# Parabolan Dust (`v0.1.5-demo`) — Emotional Canvas

> **Method:** Game Design Emotional Canvas (feeling, texture, sensory palette, anti-patterns, creative heuristics, and moodboard brief).  
> **Date:** 2026-12-09

---

## Target Feeling
- **Target feeling:** **3 A.M. Cursed-Hardware Intimacy**
- **Short definition:** The uncanny, slightly funny, quietly lonely feeling of sitting alone in front of a warm, humming 1990s computer that knows you've been here before—and might be messing with you.
- **Why it matters:** Without this singular center, *Parabolan Dust* risks reading as a random grab-bag of internet memes and roguelike mechanics. With it, every bizarre shift (a depressed door, a Win95 BSOD, a ghosted scribble on the back of your tablet, a cold mug of coffee in a dim apartment) feels like it belongs to the same sleepless night.

---

## Emotional Texture
- **Adjectives:** Sleepless, phosphor-lit, wry, liminal, smudged, claustrophobic yet cozy.
- **Sensations:** The static crackle of a CRT screen warming up; the click of a stiff keyboard in a quiet room; eyes stinging slightly at 3 a.m.; the strange comfort of a single tungsten lamp in a small flat.
- **Emotional tensions:** Dread vs. deadpan humor; familiarity ("I've walked this corridor") vs. unreliability ("my own UI just crashed on purpose"); isolation vs. quirky companionship (Meowbert, Arp, Gio, Emma).
- **State of mind:** Alert, slightly paranoid, amused at your own misfortune, compelled to poke the machine one more time to see what breaks.

---

## Emotional Field
- **Adjacent feelings (lean into):**
  - *Darkly absurd humor* (laughing out loud when a depressed door threatens `rm -f /room/door`)
  - *Haunted nostalgia* (Win95 grey chrome, VHS pause static, DVD screensaver bouncing in the dark)
  - *Quiet exhaustion* (coffee running low, late-night apartment decompression between loops)
  - *Mischievous curiosity* (flipping the tablet, reading `/room/enemy.stat`, poking `sudo`)
- **Contrasting feelings (avoid):**
  - *Epic fantasy solemnity* (generic "chosen warrior in a long-gone kingdom" grandeur)
  - *Glossy AAA adrenaline* (hyper-polished spectacle, clean modern minimalism, loud esports hype)
  - *Cynical cruelty* (mean-spirited jumpscares or hopeless misery without wit or warmth)
  - *Sterile productivity* (feeling like actual daytime office work or a dry coding exam)

---

## Emotional Palette
- **Visuals:** Phosphor green (`#40f259`) and bruised CRT blacks; 360×270 pixelated 3D spaces (`memory_pixelate.gdshader`) with soft peripheral degradation; flat 2D DOOM-style cutouts standing in moody, foggy rooms; Win95 battleship grey and harsh BSOD blue as sudden tonal jolts.
- **Materials:** Scratched matte plastic tablet casing, smudged glass, damp tiled floors with faint oil/water sheen, peeling plaster and decrepit apartment wallpaper, pencil graphite on scrap paper.
- **Audio:** Mechanical key clicks, PC boot/shutdown hums, VHS tape hiss on pause, BPM-synced pulse, warm-weird synth loops that warp into `badhabit.ogg` when starving or `onvergeofdeath.ogg` near death, and crunchy, unmistakable retro-OS error stings.
- **Environment:** Windowless liminal corridors, cramped offices, dimly lit concrete rooms—contrasted against the tiny, cluttered, late-night tungsten-and-moonlight sanctuary of `FlatHub3D`.
- **Objects:** The handheld 3D tablet (with 20%-faded ghost notes from dead runs), coffee mug, flickering fluorescent tubes, rusted cans, alarm clock, CRT television, vintage laptop.
- **Characters:** Offbeat, slightly frayed survivors and anomalies—Meowbert's scrappy, fast-talking energy; the melancholic, self-aware door; NPCs whose attitudes remember how you treated them.
- **Narrative tone:** Dry, self-aware, slightly broken-machine poetry mixed with internet-native deadpan wit. Implied melancholy underneath jokes—never melodramatic.

---

## Anti-Patterns
1. **Generic high-fantasy opening prose:** The solemn "long gone contry" warrior monologue in the normal intro clashes with the game's real, sharp, cursed-PC voice and makes the opening feel emotionally anonymous.
2. **Silent climaxes:** When a fake BSOD hits or an enemy dies in silence (due to missing SFX), the tactile hardware illusion snaps—turning uncanny surprise into "oh, that's unfinished."
3. **Clean, untouched surfaces:** Overly crisp 4K textures or modern flat-UI polish break the smudged, low-memory, late-90s hardware dream.
4. **Over-explaining the joke:** Long exposition blocks kill deadpan comedy; a single line like `rm -f /room/door` carries more weight than a paragraph of lore.
5. **Unfair mechanical irritation:** If a meta-boss feels like fighting broken input (e.g., trackpad OCR failing to read a letter) instead of fighting a mischievous machine, playful paranoia turns into real-world annoyance.

---

## Design Heuristics
1. **Smudged hardware over clean software** — every screen should feel like an object you hold, tilt, or scratch.
2. **Deadpan wit over solemn lore** — let dread peek through humor rather than lecturing the player to feel sad.
3. **3 a.m. intimacy over spectacle** — one flickering lamp and a quiet hum beat fireworks.
4. **The UI is an unreliable character** — when the machine misbehaves, it should feel personal and intentional.
5. **Memory leaves physical residue** — past loops should linger like faint pencil marks, never clean wipes.
6. **Audio sells the punchline** — every glitch, flip, and crash deserves a tactile, retro-hardware sound.

---

## Evaluation
- **Strongest emotional signal:** The **20%-ghosted tablet back + `FlatHub3D` late-night apartment + Win95 BSOD / Depressed Door** triad. Together they nail *3 A.M. Cursed-Hardware Intimacy* with zero ambiguity.
- **Weakest or conflicting signal:** The **84-second Normal Intro** (solemn fantasy framing + unedited typos) feels borrowed from a completely different game, and the **7 missing SFX hooks** leave key emotional punctuation mute.
- **Overall coherence:** **High (8/10) once inside the game; fragmented (4/10) in the first 90 seconds.** The core aesthetic, music, tablet hardware, and flat hub sing in harmony—only the front door (intro tone) and missing audio stings pull against the center.

---

## Moodboard Brief
- **Target feeling:** 3 A.M. Cursed-Hardware Intimacy
- **Three defining descriptors:** Phosphor-lit, wryly haunted, tactilely worn
- **Adjacent feelings to lean into:** Deadpan absurdity, haunted 90s nostalgia, quiet sleepless exhaustion, mischievous curiosity
- **Contrasting feelings to avoid:** Generic epic fantasy, glossy AAA hype, mean-spirited jumpscares, sterile daytime software
- **Visual references to seek:** *Inscryption* Act 3 / *Pony Island* UI hijacks, PS1/late-90s low-res dithered 3D interiors, CRT phosphor bloom, Windows 95 error chrome, Eastern European late-night apartment lighting (tungsten lamp + cool streetlight through window)
- **Audio references to seek:** 90s PC BIOS beeps and HDD spin-up, VHS pause static, muted lo-fi/chiptune-tinged synth loops, crunchy Win95 chord/error stings, distant fridge hum
- **Narrative tone:** Laconic, self-aware, deadpan—funny on the surface, quietly lonely underneath
- **No-go elements:** High-fantasy monologue clichés, silent crash/combat moments, pristine modern UI vectors, 4K realistic sheen
