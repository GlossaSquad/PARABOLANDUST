#!/usr/bin/env python3
"""Generate ready-to-post promotional Markdown files for each ParabolanDust composition."""

from __future__ import annotations

import argparse
from dataclasses import dataclass
from pathlib import Path

from render_music_videos import REPO_ROOT, TRACKS, probe_duration


@dataclass(frozen=True)
class PromoMeta:
    category: str
    bpm: str
    mood: str
    context: str
    hook: str
    genre_tags: tuple[str, ...]


PROMO_BY_SLUG: dict[str, PromoMeta] = {
    "avery": PromoMeta(
        category="Boss / Encounter Theme",
        bpm="138 / 112 BPM",
        mood="Tense, relentless, urgent",
        context="Plays during the Door Boss chase and the Pencil-on-Paper handwriting boss encounter (when your 3D tablet is taken away).",
        hook="When the tablet disappears and you have to fight with a pencil on paper — or outrun the door itself.",
        genre_tags=("bossmusic", "indiegameost", "breakbeat", "darkelectronic"),
    ),
    "badhabit": PromoMeta(
        category="Exploration / Starving State",
        bpm="90 BPM",
        mood="Hollow, uneasy, liminal",
        context="Plays while exploring Nowhere in a starving/low-resource state.",
        hook="Static behind warm CRT glass. Running on empty in a shifting corridor.",
        genre_tags=("darkambient", "liminal", "indieost", "psychologicalhorror"),
    ),
    "beforeintro": PromoMeta(
        category="Pre-Intro / Unreleased Draft",
        bpm="—",
        mood="Quiet, expectant, eerie",
        context="Early pre-intro sequence composition from the ParabolanDust archive.",
        hook="Before the terminal boots, before the first line prints.",
        genre_tags=("ambient", "vgm", "indiegamedev", "synth"),
    ),
    "completewaste": PromoMeta(
        category="Rhythm Battle — Phase 2",
        bpm="148 BPM",
        mood="Frantic, high-energy, driving",
        context="Powers Part 2 of the in-game FNF-style rhythm encounter.",
        hook="148 BPM terminal rhythm escalation — miss a beat and lose the thread.",
        genre_tags=("rhythmgames", "fnf", "148bpm", "bossbattle"),
    ),
    "deception": PromoMeta(
        category="Secret Boss — Win95 BSOD",
        bpm="140 BPM",
        mood="Glitchy, paranoid, retro-digital",
        context="Theme for the secret Windows 95 Blue Screen of Death desktop boss.",
        hook="FATAL EXCEPTION 0E. Beat Minesweeper before the memory dump hits 100%.",
        genre_tags=("win95", "bsod", "glitch", "synthwave"),
    ),
    "dercdes": PromoMeta(
        category="Exploration Variant",
        bpm="—",
        mood="Drifting, introspective, atmospheric",
        context="Randomized exploration track while navigating shifting rooms on the 3D tablet.",
        hook="Every swallowed word prints another corridor in Nowhere.",
        genre_tags=("ambient", "indiegameost", "experimental", "roguelike"),
    ),
    "does_doors_dream_of_no_kicks": PromoMeta(
        category="Character / Boss Door Theme",
        bpm="—",
        mood="Melancholic, strange, off-kilter",
        context="Theme tied to the sentient Door encounter ('door_sad').",
        hook="Even the doors in Nowhere remember every kick.",
        genre_tags=("experimental", "indieost", "surreal", "vgm"),
    ),
    "duo_of_literacy": PromoMeta(
        category="Character Dialogue — Arp & Gio",
        bpm="102 BPM",
        mood="Bittersweet, conversational, fragile",
        context="Plays during encounters with the Lost Pair (Arp & Gio).",
        hook="Two halves of one memory trying to speak without interrupting each other.",
        genre_tags=("charactertheme", "indieost", "lofi", "narrativegame"),
    ),
    "duo_of_loneliness": PromoMeta(
        category="Character Dialogue — Arp & Gio (Alt)",
        bpm="88 BPM",
        mood="Lonely, gentle, reflective",
        context="Alternate dialogue theme for the Lost Pair and the silence-merge puzzle.",
        hook="Stay silent for ten seconds. Let them remember who they are.",
        genre_tags=("ambient", "melancholic", "indiegame", "soundtrack"),
    ),
    "duo_of_one": PromoMeta(
        category="Character Archive — Lost Pair",
        bpm="—",
        mood="Unifying, poignant, slow-burn",
        context="Archive variation for Arp & Gio merging back into Ed.",
        hook="Two voices, one name remembered.",
        genre_tags=("indieost", "emotional", "synth", "vgm"),
    ),
    "FirstEncounter": PromoMeta(
        category="Regular Combat Theme",
        bpm="128 BPM",
        mood="Punchy, tense, tactical",
        context="Default battle theme for regular terminal combat encounters (Fluffy Rabbit, Static Hound, Syntax Leech, Flag Jammer).",
        hook="30 characters per turn. Pipe your commands or get countered.",
        genre_tags=("battletheme", "roguelike", "128bpm", "indiegame"),
    ),
    "gublslsl": PromoMeta(
        category="Ambient Rooms Archive",
        bpm="—",
        mood="Surreal, murky, liminal",
        context="Room ambience composition from the Nowhere floor archive.",
        hook="Somewhere between a damp hallway and a forgotten vent.",
        genre_tags=("liminalspace", "darkambient", "indieost", "sounddesign"),
    ),
    "intro": PromoMeta(
        category="Opening Intro Sequence",
        bpm="92 BPM",
        mood="Moody, mysterious, slow-building",
        context="Plays during the opening terminal boot & unreliable-narrator intro sequence.",
        hook="You didn't come to Nowhere to be forgotten. You came to forget.",
        genre_tags=("introtheme", "psychological", "indieost", "retro"),
    ),
    "mainmenu": PromoMeta(
        category="Main Menu Theme (Full)",
        bpm="110 BPM",
        mood="Hypnotic, iconic, late-night CRT",
        context="Full layered main menu loop chained after the plain intro screensaver.",
        hook="Late-night CRT glow. The DVD logo bounces across the terminal.",
        genre_tags=("maintheme", "indieost", "synth", "terminal"),
    ),
    "mainmenuplain": PromoMeta(
        category="Main Menu / DVD Screensaver",
        bpm="110 BPM",
        mood="Minimal, calm, nocturnal",
        context="Plays during the startup DVD screensaver before transitioning into the full Main Menu loop.",
        hook="Press any key to wake the tablet.",
        genre_tags=("minimal", "ambient", "menuscreen", "indiegame"),
    ),
    "mine": PromoMeta(
        category="Archive Composition",
        bpm="—",
        mood="Expansive, deep, meditative",
        context="Extended standalone/archive composition from the ParabolanDust music folder.",
        hook="Five minutes inside the static.",
        genre_tags=("experimental", "electronic", "indiemusic", "longform"),
    ),
    "nyaaaanveryooour": PromoMeta(
        category="Shop Theme — Nyanbert / Meowbert (Alt)",
        bpm="—",
        mood="Playful, quirky, slightly uncanny",
        context="Alternate shop music when browsing items with Nyanbert / Meowbert.",
        hook="Nyanbert's shop is open. Spend your coins, maybe go outside.",
        genre_tags=("shoptheme", "quirky", "indieost", "chiptune"),
    ),
    "nyanbert": PromoMeta(
        category="Character / Shop — Nyanbert",
        bpm="—",
        mood="Warm, offbeat, bittersweet",
        context="Nyanbert's signature character track — always nudging you to step away from the screen.",
        hook="He mirrors you, and he never says the truth out loud.",
        genre_tags=("charactertheme", "indiegame", "synthpop", "vgm"),
    ),
    "plsssgetfrompccc": PromoMeta(
        category="Flat Hub Ambient",
        bpm="94 BPM",
        mood="Quiet, late-night, claustrophobic",
        context="Plays in FlatHub3D — your dim late-night apartment when stepping back from the tablet.",
        hook="Please get off the PC. The phone is ringing in the other room.",
        genre_tags=("ambient", "lofi", "psychological", "indieost"),
    ),
    "Project_19": PromoMeta(
        category="Ending / Credits Theme",
        bpm="—",
        mood="Reflective, heavy, resolving",
        context="Plays during the demo ending / credits after standing up from the PC.",
        hook="Heavy footsteps outside the apartment door. End of demo.",
        genre_tags=("endingtheme", "credits", "indieost", "emotional"),
    ),
    "Project_5": PromoMeta(
        category="Secret Boss — Win95 BSOD (Rare)",
        bpm="—",
        mood="Erratic, sharp, intense",
        context="Rare alternate theme (15% roll) during the Win95 BSOD desktop battle.",
        hook="Rare fatal exception roll. No safe mode left.",
        genre_tags=("glitch", "electronic", "secretboss", "indieost"),
    ),
    "Project_8": PromoMeta(
        category="Menu Archive Theme",
        bpm="—",
        mood="Crisp, minimal, brooding",
        context="Unused/archive menu composition from the game's menu folder.",
        hook="An alternate boot sequence from the ParabolanDust archive.",
        genre_tags=("menumusic", "synth", "indiegamedev", "vgm"),
    ),
    "Project_9": PromoMeta(
        category="Rhythm Battle — Phase 1",
        bpm="136 BPM",
        mood="Energetic, syncopated, arcade",
        context="Powers Part 1 of the FNF-style terminal rhythm boss battle.",
        hook="136 BPM arrow-storm inside a psychological terminal roguelike.",
        genre_tags=("rhythmgames", "136bpm", "electronic", "indieost"),
    ),
    "purrrrrweyour": PromoMeta(
        category="Shop Theme — Nyanbert / Meowbert",
        bpm="118 BPM",
        mood="Bouncy, cozy-weird, rhythmic",
        context="Primary shop theme for overgrown_shop and retro_diner.",
        hook="Coins, heals, bombs, and cryptic advice from a cat at the counter.",
        genre_tags=("shopmusic", "indieost", "upbeat", "vgm"),
    ),
    "rare_intro": PromoMeta(
        category="Rare Intro Sequence",
        bpm="96 BPM",
        mood="Uncanny, alternate, unsettling",
        context="Rare opening intro roll that subtly shifts the tone of your run from frame one.",
        hook="You rolled the rare boot sequence. Something is slightly off.",
        genre_tags=("rare", "intro", "indieost", "psychological"),
    ),
    "rebel": PromoMeta(
        category="Floor Boss Theme",
        bpm="142 BPM",
        mood="Aggressive, driving, defiant",
        context="Boss battle theme for brick_bunker / mystic_cave encounters (Rust Warden / Null Auditor).",
        hook="142 BPM boss pressure — cut the right wires or get locked out.",
        genre_tags=("bossbattle", "142bpm", "industrial", "indieost"),
    ),
    "shoegaze_example": PromoMeta(
        category="Exploration — Shoegaze Variant",
        bpm="—",
        mood="Hazy, washed-out, nostalgic",
        context="Shoegaze-tinged exploration track in the randomized room music pool.",
        hook="Distorted guitars drifting through dusty fluorescent hallways.",
        genre_tags=("shoegaze", "indierock", "dreampop", "indieost"),
    ),
    "shopisclosed": PromoMeta(
        category="Character Archive — Shop Closed",
        bpm="—",
        mood="Deadpan, playful, abrupt",
        context="Archive shop-closed cat theme ('shop is closed, no stock is available, and either way you are not getting any discounts further').",
        hook="No stock. No discounts. Come back next loop.",
        genre_tags=("shoptheme", "indiegame", "quirky", "vgm"),
    ),
    "sorry": PromoMeta(
        category="Character Dialogue — Emma / Motherly Figure",
        bpm="84 BPM",
        mood="Sorrowful, heavy, guilt-laden",
        context="Plays during earlier encounters with Emma (Motherly Figure) before the final confrontation.",
        hook="84 BPM quiet guilt. She asks why you won't just come home.",
        genre_tags=("narrative", "melancholic", "piano", "indieost"),
    ),
    "sun": PromoMeta(
        category="Archive Composition",
        bpm="—",
        mood="Warm, bittersweet, luminous",
        context="Standalone composition from the gamemusic archive.",
        hook="Sunlight you haven't stepped outside to feel in weeks.",
        genre_tags=("indiemusic", "electronic", "atmospheric", "ost"),
    ),
    "testautoeq": PromoMeta(
        category="Exploration Variant",
        bpm="—",
        mood="Crisp, textured, hypnotic",
        context="Exploration track added in the randomized room music pool.",
        hook="Walking the shifting rooms with only 30 characters of memory.",
        genre_tags=("electronic", "indieost", "roguelike", "ambient"),
    ),
    "thefurtehdskls": PromoMeta(
        category="Deep Exploration Theme",
        bpm="96 BPM",
        mood="Deep, shadowy, tense",
        context="Plays in deeper exploration rooms (`explore_deep`).",
        hook="Deeper down the floor graph, where the static gets thicker.",
        genre_tags=("darkambient", "96bpm", "dungeoncrawler", "indieost"),
    ),
    "uponyour_unglyheir": PromoMeta(
        category="Heavy Combat / BSOD Closet",
        bpm="150 BPM",
        mood="Crushing, intense, relentless",
        context="Heavy combat track (`combat_heavy`) used in bsod_closet and high-stakes boss fights.",
        hook="150 BPM heavy pressure. No room for typos.",
        genre_tags=("heavymusic", "bossfight", "150bpm", "indieost"),
    ),
    "uppeal": PromoMeta(
        category="Exploration / Character Variant",
        bpm="—",
        mood="Floating, melodic, elusive",
        context="Exploration track in the randomized Nowhere pool.",
        hook="An appeal echoing from somewhere past the next locked door.",
        genre_tags=("electronic", "melodic", "indieost", "vgm"),
    ),
    "waldkfr2": PromoMeta(
        category="Exploration Alt Theme",
        bpm="98 BPM",
        mood="Restless, eerie, pulsing",
        context="Alternate exploration loop (`explore_alt`) for tiled_corridor and liminal_bedroom.",
        hook="Tiled corridors and flickering ceiling lights at 98 BPM.",
        genre_tags=("liminal", "98bpm", "indieost", "synth"),
    ),
    "walktrhouht": PromoMeta(
        category="Primary Exploration Theme",
        bpm="105 BPM",
        mood="Steady, uncanny, wandering",
        context="Primary exploration loop (`explore`) for liminal_office, cleanly looping at 39s.",
        hook="Typing `look`, `open`, and moving room to room in Nowhere.",
        genre_tags=("exploration", "105bpm", "indieost", "roguelike"),
    ),
    "WHAT_ARE_YOUWAINTINFOOOOR": PromoMeta(
        category="Final Boss — Emma Confrontation",
        bpm="160 BPM",
        mood="Explosive, chaotic, overwhelming",
        context="Plays during Emma's (Motherly Figure) unwinnable Final Boss confrontation (`combat_urgent`).",
        hook="160 BPM climax. She finally notices you ignoring every call.",
        genre_tags=("finalboss", "160bpm", "breakcore", "indieost"),
    ),
}


def format_duration(seconds: float) -> str:
    mins = int(seconds // 60)
    secs = int(round(seconds % 60))
    if secs == 60:
        mins += 1
        secs = 0
    return f"{mins}:{secs:02d}"


def build_promo_markdown(slug: str, title: str, audio_rel: str, duration_sec: float) -> str:
    meta = PROMO_BY_SLUG[slug]
    dur_str = format_duration(duration_sec)
    bpm_line = f"- **BPM:** {meta.bpm}\n" if meta.bpm != "—" else ""
    hashtags = " ".join(f"#{tag}" for tag in ("ParabolanDust", "GlossaSquad", *meta.genre_tags))
    yt_tags = ", ".join([
        "ParabolanDust",
        "Parabolan Dust OST",
        title,
        "GlossaSquad",
        "Indie Game Soundtrack",
        "Psychological Roguelike",
        "Godot Game Music",
        *[tag for tag in meta.genre_tags],
    ])

    yt_context = meta.context.replace("`", "")
    return f"""# {title} — ParabolanDust OST

## Track Info
- **Video File:** `{slug}.mp4`
- **Source Audio:** `{audio_rel}`
- **Duration:** {dur_str} ({duration_sec:.1f}s)
- **Category:** {meta.category}
{bpm_line}- **Mood:** {meta.mood}
- **In-Game Context:** {meta.context}

---

## YouTube Title & Description

**Title:**
`{title} | ParabolanDust Original Soundtrack`

**Description:**
```text
"{title}" from the ParabolanDust Original Soundtrack (by GlossaSquad).

{meta.hook}
{yt_context}

About ParabolanDust:
ParabolanDust is a 3D terminal-driven psychological roguelike built in Godot 4.7. Navigate shifting rooms through a handheld 3D tablet, type plain-word or shell-style commands, face meta-bosses, and uncover what waits outside your apartment door.

Play / Follow the Project:
- GitHub: https://github.com/GlossaSquad/PARABOLANDUST
- Discord: https://discord.gg/DSCk7Wz4P

{hashtags}
```

**YouTube Tags:**
`{yt_tags}`

---

## Short-Form Caption (TikTok / YouTube Shorts / Instagram Reels)

```text
{meta.hook}

Track: "{title}" — ParabolanDust OST ({meta.category})
Play the demo on GitHub (GlossaSquad/PARABOLANDUST).

{hashtags} #indiegamedev #vgm
```

---

## X / Bluesky / Discord Post

```text
New track from the ParabolanDust OST: "{title}" ({dur_str})

{meta.hook}

Built for our 3D terminal psychological roguelike in Godot 4.7.
Repo & playable demo: https://github.com/GlossaSquad/PARABOLANDUST
```
"""


def main(out_dir: Path) -> int:
    out_dir.mkdir(parents=True, exist_ok=True)
    index_rows: list[str] = []

    for track in TRACKS:
        audio_path = REPO_ROOT / track.audio_relpath
        dur = probe_duration(audio_path)
        meta = PROMO_BY_SLUG[track.slug]
        md_text = build_promo_markdown(track.slug, track.title, track.audio_relpath, dur)
        md_path = out_dir / f"{track.slug}.md"
        md_path.write_text(md_text, encoding="utf-8")
        index_rows.append(
            f"| [{track.title}](./{track.slug}.md) | `{track.slug}.mp4` | {format_duration(dur)} | {meta.category} | {meta.bpm} |"
        )

    index_content = (
        "# ParabolanDust OST — Video & Promo Pack\n\n"
        f"Contains **{len(TRACKS)}** MP4 videos (in-game DVD terminal screensaver) and ready-to-post `.md` promo copy for each composition.\n\n"
        "| Track | Video | Duration | Category | BPM |\n"
        "|---|---|---|---|---|\n"
        + "\n".join(index_rows)
        + "\n"
    )
    (out_dir / "00_INDEX.md").write_text(index_content, encoding="utf-8")
    print(f"Generated {len(TRACKS)} track .md files + 00_INDEX.md in {out_dir}")
    return 0


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Generate promotional Markdown files for all tracks.")
    parser.add_argument("--out", type=Path, default=REPO_ROOT / "gamemusic" / "videos")
    args = parser.parse_args()
    raise SystemExit(main(args.out))
