(() => {
  "use strict";

  const APP_ORDER = ["game", "bosses", "music", "readme", "download", "bios", "trash"];
  const CHAR_LIMIT = 30;
  const NOTES_KEY = "parabolandust_tablet_notes_v1";

  const SHOTS = {
    combat: {
      src: "assets/shots/shot_combat.png",
      alt: "Combat room facing Static Hound with the handheld terminal tablet",
      caption: "Combat: Static Hound — compose atk | foc; within 30 chars.",
    },
    menu: {
      src: "assets/shots/shot_menu.png",
      alt: "ParabolanDust main menu showing pixel 3D room and handheld tablet",
      caption: "Main Menu — New Game, Continue, Saves, and F10 BIOS on the handheld tablet.",
    },
    flathub: {
      src: "assets/shots/shot_flathub.png",
      alt: "3D Small Flat Hub room with CRT television, couch, and stove",
      caption: "FlatHub3D — Return to the Small Flat between Ouroboros loops.",
    },
  };

  const BOSSES = {
    win95_bsod: {
      id: "win95_bsod",
      label: "WIN95 BSOD // 0x0000000E",
      intent: "Intent: Spawning Minesweeper, Paint & Solitaire gauntlet.",
      desc: "Desktop boss gauntlet escalating from Win95 to Win98 to XP. Clear Minesweeper, Paint, and Solitaire while parrying Clippy popups and fatal exceptions.",
      hp: 100,
      maxHp: 100,
    },
    door_boss: {
      id: "door_boss",
      label: "DOOR BOSS // CORRIDOR CHASE",
      intent: "Intent: Slamming hallway locks & Simon-Says door traps.",
      desc: "A jagged-eyed wooden door stalking the shifting rooms. Survive the chase and break through its locked corridor minigames.",
      hp: 120,
      maxHp: 120,
    },
    pencil_boss: {
      id: "pencil_boss",
      label: "PENCIL PAPER // MARGINS",
      intent: "Intent: Rewriting your syntax buffer in graphite.",
      desc: "Notebook-sheet apparition wielding an oversized No. 2 pencil. Turns combat into live handwriting & margin survival.",
      hp: 90,
      maxHp: 90,
    },
    rhythm_phantom: {
      id: "rhythm_phantom",
      label: "RHYTHM PHANTOM // BEAT SYNC",
      intent: "Intent: Launching FNF rhythm sequence at 136 BPM.",
      desc: "Glitched phantom encountered via the fnf command. Match the arrows to stay standing when the room turns musical.",
      hp: 110,
      maxHp: 110,
    },
  };

  const TRACKS = [
    { file: "assets/audio/music/mainmenu.ogg", label: "01. mainmenu.ogg — Title Room" },
    { file: "assets/audio/music/first_encounter.ogg", label: "02. FirstEncounter.ogg — Combat Loop" },
    { file: "assets/audio/music/doors_kicks.ogg", label: "03. does doors dream of no kicks.ogg — Door Chase" },
    { file: "assets/audio/music/duo_loneliness.ogg", label: "04. duo of loneliness.ogg — Small Flat" },
  ];

  const ERROR_JOKES = [
    { title: "Windows", body: "Task Failed Successfully.", btns: ["OK", "Also OK"] },
    { title: "Error 0xDEAD", body: "Keyboard not found. Press F.", btns: ["Press F", "Panic"] },
    { title: "Low Memory", body: "Not enough RAM to dodge.", btns: ["Accept Fate", "Download RAM"] },
    { title: "Clippy Advice", body: "Clippy recommends deleting System32.", btns: ["Ask Nyanbert", "Sure!"] },
    { title: "DirectX 0.1", body: "Parry skill.dll is missing.", btns: ["Ignore", "Skill Issue"] },
    { title: "PARABOLAN.SYS", body: "Dust detected inside motherboard.", btns: ["Blow On It", "Add More"] },
    { title: "System Clock", body: "It has been 11:59 PM for 3 days.", btns: ["Sync", "Embrace"] },
  ];

  const NYANBERT_TIPS = [
    "Mrrp! Type <code>open bosses</code> in your tablet to test <code>atk</code> on the real sprites!",
    "Psst... try <code>@flip</code> on the tablet. Someone scratched a BIOS code on the back casing!",
    "In ParabolanDust, spaces don't count toward your 30-char limit. Pipe commands like <code>foc | atk;</code>!",
    "Open <code>JUKEBOX.OGG</code> to hear original FL Studio tracks straight from the game.",
    "Press <code>F10</code> anytime to open BIOS and escalate the desktop from Win95 to Win98 or WinXP!",
  ];

  const state = {
    zTop: 30,
    activeApp: "game",
    sfxEnabled: true,
    sudoUnlocked: false,
    cursedClock: true,
    tabletFlipped: false,
    tabletHidden: false,
    cmdHistory: [],
    cmdHistoryIdx: -1,
    activeBoss: "win95_bsod",
    bossAnimState: "idle", // idle | attack | hurt | dead
    bossFrame: 0,
    trackIndex: 0,
    nyanTipIndex: 0,
    nyanTalkTimer: null,
  };

  // --- SFX Helper ---
  const sfxCache = {};
  function playSfx(name, volume = 0.35) {
    if (!state.sfxEnabled) return;
    try {
      if (!sfxCache[name]) {
        sfxCache[name] = new Audio(`assets/audio/sfx/${name}.ogg`);
      }
      const clip = sfxCache[name].cloneNode();
      clip.volume = volume;
      clip.play().catch(() => {});
    } catch (_) {}
  }

  // --- Boot Sequence ---
  function initBoot() {
    const bootEl = document.getElementById("boot-screen");
    const logEl = document.getElementById("boot-log");
    const barEl = document.getElementById("boot-progress-bar");
    const skipBtn = document.getElementById("boot-skip");
    const prefersReduced = window.matchMedia("(prefers-reduced-motion: reduce)").matches;

    let done = false;
    const finishBoot = () => {
      if (done) return;
      done = true;
      bootEl.classList.add("is-done");
      setTimeout(() => bootEl.remove(), 260);
    };

    if (prefersReduced) {
      finishBoot();
      return;
    }

    const lines = [
      "PARABOLAN-OS POST CHECK... 64MB RAM OK",
      "MOUNTING /room/flathub3d & /dev/tablet0... OK",
      "LOADING WIN95 KIT & CONSOLAB.TTF... OK",
      "ALL FILES ARE SAFE. LAUNCHING DESKTOP...",
    ];

    lines.forEach((line, idx) => {
      setTimeout(() => {
        if (done) return;
        logEl.textContent += (idx > 0 ? "\n" : "") + "> " + line;
        barEl.style.width = `${((idx + 1) / lines.length) * 100}%`;
      }, idx * 240);
    });

    const autoTimer = setTimeout(finishBoot, 1350);

    const skip = () => {
      clearTimeout(autoTimer);
      playSfx("term", 0.25);
      finishBoot();
    };
    skipBtn.addEventListener("click", skip);
    bootEl.addEventListener("click", (e) => {
      if (e.target === bootEl) skip();
    });
    window.addEventListener(
      "keydown",
      (e) => {
        if (!done && (e.key === "Enter" || e.key === " " || e.key === "Escape")) {
          e.preventDefault();
          skip();
        }
      },
      { once: true }
    );
  }

  // --- Window Manager ---
  const windows = new Map();
  document.querySelectorAll(".win-window").forEach((el) => {
    windows.set(el.dataset.app, el);
  });

  function renderTaskbar() {
    const host = document.getElementById("taskbar-windows");
    host.innerHTML = "";
    windows.forEach((win, app) => {
      if (win.dataset.openState !== "open" && win.dataset.openState !== "minimized") return;
      const btn = document.createElement("button");
      btn.type = "button";
      btn.className = "win-btn taskbar-tab" + (state.activeApp === app && !win.hidden ? " is-active" : "");
      btn.innerHTML = `<img src="${win.dataset.icon}" alt="" width="14" height="14" /><span>${win.dataset.title}</span>`;
      btn.addEventListener("click", () => {
        if (win.hidden) {
          openApp(app);
        } else if (state.activeApp === app) {
          minimizeApp(app);
        } else {
          focusApp(app);
        }
      });
      host.appendChild(btn);
    });
  }

  function focusApp(app) {
    const win = windows.get(app);
    if (!win) return;
    windows.forEach((w) => w.classList.remove("is-active"));
    state.zTop += 1;
    win.style.zIndex = String(state.zTop);
    win.classList.add("is-active");
    state.activeApp = app;
    renderTaskbar();
  }

  function openApp(app) {
    const win = windows.get(app);
    if (!win) return false;
    win.hidden = false;
    win.dataset.openState = "open";
    focusApp(app);
    playSfx("term", 0.22);
    closeStartMenu();
    return true;
  }

  function minimizeApp(app) {
    const win = windows.get(app);
    if (!win) return;
    win.hidden = true;
    win.dataset.openState = "minimized";
    win.classList.remove("is-active");
    if (state.activeApp === app) state.activeApp = null;
    renderTaskbar();
  }

  function closeApp(app) {
    const win = windows.get(app);
    if (!win) return;
    win.hidden = true;
    win.dataset.openState = "closed";
    win.classList.remove("is-active");
    if (state.activeApp === app) state.activeApp = null;
    renderTaskbar();
  }

  function toggleMaximize(app) {
    const win = windows.get(app);
    if (!win) return;
    win.classList.toggle("is-maximized");
    focusApp(app);
  }

  // Initialize initial open state for PARABOLAN.EXE
  const gameWin = windows.get("game");
  if (gameWin) {
    gameWin.dataset.openState = "open";
    gameWin.style.zIndex = String(state.zTop);
  }

  // Wire window controls & dragging
  windows.forEach((win, app) => {
    win.addEventListener("pointerdown", () => focusApp(app));

    win.querySelectorAll("[data-action]").forEach((btn) => {
      btn.addEventListener("click", (e) => {
        e.stopPropagation();
        const act = btn.dataset.action;
        if (act === "minimize") minimizeApp(app);
        if (act === "maximize") toggleMaximize(app);
        if (act === "close") closeApp(app);
      });
    });

    const handle = win.querySelector("[data-drag-handle]");
    if (handle) {
      makeDraggable(win, handle, () => focusApp(app));
    }
  });

  function makeDraggable(target, handle, onStart) {
    let dragging = false;
    let startX = 0;
    let startY = 0;
    let origLeft = 0;
    let origTop = 0;

    handle.addEventListener("pointerdown", (e) => {
      if (e.target.closest("button") || target.classList.contains("is-maximized")) return;
      if (window.innerWidth <= 768) return;
      dragging = true;
      onStart?.();
      const rect = target.getBoundingClientRect();
      startX = e.clientX;
      startY = e.clientY;
      origLeft = rect.left;
      origTop = rect.top;
      handle.setPointerCapture(e.pointerId);
    });

    handle.addEventListener("pointermove", (e) => {
      if (!dragging) return;
      const dx = e.clientX - startX;
      const dy = e.clientY - startY;
      const maxX = window.innerWidth - 120;
      const maxY = window.innerHeight - 90;
      const nx = Math.max(-target.offsetWidth + 140, Math.min(maxX, origLeft + dx));
      const ny = Math.max(0, Math.min(maxY, origTop + dy));
      target.style.left = `${nx}px`;
      target.style.top = `${ny}px`;
    });

    const endDrag = () => {
      dragging = false;
    };
    handle.addEventListener("pointerup", endDrag);
    handle.addEventListener("pointercancel", endDrag);
  }

  // Desktop Icons + Any [data-open] triggers
  document.querySelectorAll(".desktop-icon").forEach((icon) => {
    icon.addEventListener("click", () => {
      document.querySelectorAll(".desktop-icon").forEach((i) => i.classList.remove("is-selected"));
      icon.classList.add("is-selected");
      openApp(icon.dataset.open);
    });
  });

  document.querySelectorAll("button[data-open]:not(.desktop-icon)").forEach((btn) => {
    btn.addEventListener("click", () => openApp(btn.dataset.open));
  });

  // --- Start Menu & Taskbar ---
  const startBtn = document.getElementById("start-btn");
  const startMenu = document.getElementById("start-menu");

  function closeStartMenu() {
    startMenu.hidden = true;
    startBtn.setAttribute("aria-expanded", "false");
    startBtn.classList.remove("is-pressed");
  }

  startBtn.addEventListener("click", (e) => {
    e.stopPropagation();
    const open = startMenu.hidden;
    startMenu.hidden = !open;
    startBtn.setAttribute("aria-expanded", String(open));
    startBtn.classList.toggle("is-pressed", open);
    playSfx("term", 0.2);
  });

  document.addEventListener("click", (e) => {
    if (!startMenu.hidden && !startMenu.contains(e.target) && e.target !== startBtn) {
      closeStartMenu();
    }
  });

  document.getElementById("start-toggle-tablet").addEventListener("click", () => {
    toggleTabletVisibility();
    closeStartMenu();
  });

  document.getElementById("start-summon-nyanbert").addEventListener("click", () => {
    summonNyanbert();
    closeStartMenu();
  });

  document.getElementById("start-bsod").addEventListener("click", () => {
    closeStartMenu();
    triggerBsod();
  });

  // --- Screenshot Switcher ---
  const shotImg = document.getElementById("shot-img");
  const shotCaption = document.getElementById("shot-caption");
  document.querySelectorAll("[data-shot]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const info = SHOTS[btn.dataset.shot];
      if (!info) return;
      shotImg.src = info.src;
      shotImg.alt = info.alt;
      shotCaption.textContent = info.caption;
      document.querySelectorAll("[data-shot]").forEach((b) => {
        b.classList.remove("is-pressed");
        b.setAttribute("aria-selected", "false");
      });
      btn.classList.add("is-pressed");
      btn.setAttribute("aria-selected", "true");
      playSfx("term", 0.2);
    });
  });

  // --- Meta-Bosses Animated Arena ---
  const bossSprite = document.getElementById("boss-sprite");
  const bossNameLabel = document.getElementById("boss-name-label");
  const bossHpText = document.getElementById("boss-hp-text");
  const bossHpFill = document.getElementById("boss-hp-fill");
  const bossCombatLog = document.getElementById("boss-combat-log");
  const bossDesc = document.getElementById("boss-desc");
  const bossStage = document.getElementById("boss-stage");
  const bossStatusCell = document.getElementById("boss-status-cell");

  function renderBossUI() {
    const b = BOSSES[state.activeBoss];
    bossNameLabel.textContent = b.label;
    bossHpText.textContent = `HP ${b.hp}/${b.maxHp}`;
    bossHpFill.style.width = `${Math.max(0, (b.hp / b.maxHp) * 100)}%`;
    bossDesc.textContent = b.desc;
    bossStatusCell.textContent = b.hp <= 0 ? "State: DEFEATED" : `State: ${state.bossAnimState.toUpperCase()}`;
  }

  function selectBoss(id) {
    if (!BOSSES[id]) return;
    state.activeBoss = id;
    state.bossAnimState = BOSSES[id].hp <= 0 ? "dead" : "idle";
    bossCombatLog.textContent = BOSSES[id].intent;
    document.querySelectorAll("[data-boss]").forEach((btn) => {
      btn.classList.toggle("is-pressed", btn.dataset.boss === id);
    });
    renderBossUI();
    playSfx("term", 0.2);
  }

  function damageActiveBoss(dmg, sourceLabel = "atk") {
    const b = BOSSES[state.activeBoss];
    if (b.hp <= 0) {
      bossCombatLog.textContent = `${b.label} is already defeated. Click Reset HP to rematch.`;
      return;
    }
    b.hp = Math.max(0, b.hp - dmg);
    state.bossAnimState = b.hp === 0 ? "dead" : "hurt";
    bossSprite.src = `assets/bosses/${b.id}/${b.hp === 0 ? "dead" : "hurt"}.png`;
    bossStage.classList.remove("is-shake");
    void bossStage.offsetWidth;
    bossStage.classList.add("is-shake");

    if (b.hp === 0) {
      playSfx("pickup", 0.4);
      bossCombatLog.textContent = `[${sourceLabel}] ${dmg} DMG! ${b.label} crashed. Good combo, rank up!`;
    } else {
      playSfx("hit", 0.35);
      bossCombatLog.textContent = `[${sourceLabel}] Dealt ${dmg} DMG! ${b.hp} HP remaining.`;
      setTimeout(() => {
        if (BOSSES[state.activeBoss].hp > 0) {
          state.bossAnimState = "idle";
          renderBossUI();
        }
      }, 420);
    }
    renderBossUI();
  }

  function parryActiveBoss() {
    const b = BOSSES[state.activeBoss];
    if (b.hp <= 0) return;
    state.bossAnimState = "attack";
    bossSprite.src = `assets/bosses/${b.id}/attack_0.png`;
    bossCombatLog.textContent = "[!] Enemy strikes... PARRY [F] PERFECT! Counter-smash for 35 DMG!";
    playSfx("flip", 0.35);
    setTimeout(() => {
      bossSprite.src = `assets/bosses/${b.id}/attack_1.png`;
    }, 150);
    setTimeout(() => {
      damageActiveBoss(35, "PARRY COUNTER");
    }, 320);
  }

  document.querySelectorAll("[data-boss]").forEach((btn) => {
    btn.addEventListener("click", () => selectBoss(btn.dataset.boss));
  });
  document.getElementById("btn-boss-atk").addEventListener("click", () => damageActiveBoss(25, "atk"));
  document.getElementById("btn-boss-parry").addEventListener("click", parryActiveBoss);
  document.getElementById("btn-boss-reset").addEventListener("click", () => {
    const b = BOSSES[state.activeBoss];
    b.hp = b.maxHp;
    state.bossAnimState = "idle";
    bossCombatLog.textContent = b.intent;
    renderBossUI();
    playSfx("term", 0.2);
  });

  // Boss Tabs (Arena vs Cast)
  document.querySelectorAll("[data-boss-tab]").forEach((tab) => {
    tab.addEventListener("click", () => {
      const target = tab.dataset.bossTab;
      document.querySelectorAll("[data-boss-tab]").forEach((t) => {
        const sel = t.dataset.bossTab === target;
        t.classList.toggle("is-selected", sel);
        t.setAttribute("aria-selected", String(sel));
      });
      document.getElementById("boss-panel-arena").hidden = target !== "arena";
      document.getElementById("boss-panel-cast").hidden = target !== "cast";
    });
  });

  // Sprite frame ticker (real idle_0..2 animation)
  setInterval(() => {
    const bossesWin = windows.get("bosses");
    if (!bossesWin || bossesWin.hidden) return;
    const b = BOSSES[state.activeBoss];
    if (state.bossAnimState === "idle" && b.hp > 0) {
      state.bossFrame = (state.bossFrame + 1) % 3;
      bossSprite.src = `assets/bosses/${b.id}/idle_${state.bossFrame}.png`;
    }
  }, 260);

  // --- OST Jukebox + Canvas Equalizer ---
  const audioEl = document.getElementById("ost-audio");
  const playPauseBtn = document.getElementById("btn-play-pause");
  const trackTitleEl = document.getElementById("track-title");
  const trackTimeEl = document.getElementById("track-time");
  const seekEl = document.getElementById("music-seek");
  const volEl = document.getElementById("music-volume");
  const musicStatusCell = document.getElementById("music-status-cell");
  const vizCanvas = document.getElementById("audio-viz");
  const vizCtx = vizCanvas.getContext("2d");

  let audioCtx = null;
  let analyser = null;
  let freqData = null;

  function setupAnalyser() {
    if (analyser) return;
    try {
      const Ctx = window.AudioContext || window.webkitAudioContext;
      if (!Ctx) return;
      audioCtx = new Ctx();
      const src = audioCtx.createMediaElementSource(audioEl);
      analyser = audioCtx.createAnalyser();
      analyser.fftSize = 64;
      src.connect(analyser);
      analyser.connect(audioCtx.destination);
      freqData = new Uint8Array(analyser.frequencyBinCount);
    } catch (_) {
      analyser = null;
    }
  }

  function loadTrack(idx, autoPlay = false) {
    state.trackIndex = (idx + TRACKS.length) % TRACKS.length;
    const t = TRACKS[state.trackIndex];
    audioEl.src = t.file;
    audioEl.volume = Number(volEl.value);
    trackTitleEl.textContent = t.label;
    document.querySelectorAll(".playlist-item").forEach((item, i) => {
      item.classList.toggle("is-playing", i === state.trackIndex);
    });
    if (autoPlay) playTrack();
  }

  function playTrack() {
    if (!audioEl.src) loadTrack(state.trackIndex, false);
    setupAnalyser();
    if (audioCtx && audioCtx.state === "suspended") audioCtx.resume().catch(() => {});
    audioEl.play().then(() => {
      playPauseBtn.textContent = "Pause";
      musicStatusCell.textContent = "Playing";
    }).catch(() => {
      musicStatusCell.textContent = "Click Play to enable audio";
    });
  }

  function pauseTrack() {
    audioEl.pause();
    playPauseBtn.textContent = "Play";
    musicStatusCell.textContent = "Paused";
  }

  function stopTrack() {
    audioEl.pause();
    audioEl.currentTime = 0;
    seekEl.value = "0";
    playPauseBtn.textContent = "Play";
    musicStatusCell.textContent = "Stopped";
  }

  playPauseBtn.addEventListener("click", () => (audioEl.paused ? playTrack() : pauseTrack()));
  document.getElementById("btn-stop-track").addEventListener("click", stopTrack);
  document.getElementById("btn-prev-track").addEventListener("click", () => loadTrack(state.trackIndex - 1, true));
  document.getElementById("btn-next-track").addEventListener("click", () => loadTrack(state.trackIndex + 1, true));
  volEl.addEventListener("input", () => (audioEl.volume = Number(volEl.value)));
  seekEl.addEventListener("input", () => {
    if (audioEl.duration) audioEl.currentTime = (Number(seekEl.value) / 100) * audioEl.duration;
  });

  document.querySelectorAll(".playlist-item").forEach((item) => {
    item.addEventListener("click", () => loadTrack(Number(item.dataset.track), true));
  });

  audioEl.addEventListener("ended", () => loadTrack(state.trackIndex + 1, true));

  function fmtTime(sec) {
    if (!Number.isFinite(sec)) return "00:00";
    const m = Math.floor(sec / 60);
    const s = Math.floor(sec % 60);
    return `${String(m).padStart(2, "0")}:${String(s).padStart(2, "0")}`;
  }

  audioEl.addEventListener("timeupdate", () => {
    if (audioEl.duration) {
      seekEl.value = String((audioEl.currentTime / audioEl.duration) * 100);
    }
    trackTimeEl.textContent = `${fmtTime(audioEl.currentTime)} / ${fmtTime(audioEl.duration)}`;
  });

  function drawViz(ts) {
    requestAnimationFrame(drawViz);
    const w = vizCanvas.width;
    const h = vizCanvas.height;
    vizCtx.fillStyle = "#080b09";
    vizCtx.fillRect(0, 0, w, h);

    const bars = 24;
    const barW = Math.floor((w - 16) / bars);
    const playing = !audioEl.paused;

    if (analyser && playing) {
      analyser.getByteFrequencyData(freqData);
    }

    for (let i = 0; i < bars; i++) {
      let val = 0.08;
      if (playing) {
        if (analyser && freqData && freqData[i] > 0) {
          val = freqData[i] / 255;
        } else {
          // Graceful fallback pulse when AudioContext can't read cross-origin/file://
          val = 0.25 + 0.55 * Math.abs(Math.sin(ts * 0.004 + i * 0.45));
        }
      } else {
        val = 0.06 + 0.04 * Math.sin(ts * 0.002 + i * 0.6);
      }
      const bh = Math.max(4, Math.floor(val * (h - 14)));
      const x = 8 + i * barW;
      const y = h - bh - 4;
      vizCtx.fillStyle = val > 0.72 ? "#ff3b30" : val > 0.45 ? "#4af626" : "#00a896";
      vizCtx.fillRect(x, y, barW - 3, bh);
    }
  }
  requestAnimationFrame(drawViz);

  // --- BIOS, Theme Escalation & Sudo 00220011 ---
  function setOsTheme(theme) {
    document.documentElement.dataset.osTheme = theme;
    document.querySelectorAll("[data-set-theme]").forEach((b) => {
      b.classList.toggle("is-pressed", b.dataset.setTheme === theme);
    });
    playSfx("term", 0.22);
  }

  document.querySelectorAll("[data-set-theme]").forEach((btn) => {
    btn.addEventListener("click", () => setOsTheme(btn.dataset.setTheme));
  });

  document.getElementById("toggle-crt").addEventListener("change", (e) => {
    document.documentElement.classList.toggle("no-crt", !e.target.checked);
  });

  const sfxCheckbox = document.getElementById("toggle-sfx");
  const traySfxBtn = document.getElementById("tray-sfx-btn");
  function setSfx(enabled) {
    state.sfxEnabled = enabled;
    sfxCheckbox.checked = enabled;
    traySfxBtn.textContent = enabled ? "SFX:ON" : "SFX:OFF";
    traySfxBtn.setAttribute("aria-pressed", String(enabled));
  }
  sfxCheckbox.addEventListener("change", (e) => setSfx(e.target.checked));
  traySfxBtn.addEventListener("click", () => setSfx(!state.sfxEnabled));

  function unlockSudo() {
    state.sudoUnlocked = true;
    document.getElementById("bios-sudo-msg").textContent =
      "[SUDO RIGHTS GRANTED] Unlimited tablet chars + sudo bsod / sudo kill unlocked!";
    document.getElementById("bios-sudo-badge").textContent = "SUDO";
    updateBudgetUI();
    playSfx("pickup", 0.4);
    tabletPrint("[SUDO RIGHTS GRANTED] Full test & debug access unlocked.", "t-amber");
  }

  document.getElementById("bios-sudo-form").addEventListener("submit", (e) => {
    e.preventDefault();
    const input = document.getElementById("bios-code-input");
    const code = input.value.trim();
    if (code === "00220011") {
      unlockSudo();
      input.value = "";
    } else {
      playSfx("error", 0.35);
      document.getElementById("bios-sudo-msg").textContent = "Access denied. Hint: @flip the tablet.";
    }
  });

  // --- Recycle Bin Joke Popups & BSOD ---
  function spawnJokePopup() {
    const layer = document.getElementById("popup-layer");
    const joke = ERROR_JOKES[Math.floor(Math.random() * ERROR_JOKES.length)];
    const pop = document.createElement("div");
    pop.className = "win-window is-active joke-popup";
    const x = Math.max(20, Math.min(window.innerWidth - 310, 140 + Math.random() * 280));
    const y = Math.max(20, Math.min(window.innerHeight - 240, 80 + Math.random() * 180));
    pop.style.left = `${x}px`;
    pop.style.top = `${y}px`;
    state.zTop += 1;
    pop.style.zIndex = String(state.zTop);

    pop.innerHTML = `
      <div class="win-titlebar" data-drag-handle>
        <div class="win-title-left">
          <img src="assets/icons/small/warning.png" alt="" width="14" height="14" />
          <span class="win-title-text">${joke.title}</span>
        </div>
        <div class="win-controls">
          <button type="button" class="win-ctrl win-ctrl-close" aria-label="Close popup">&times;</button>
        </div>
      </div>
      <div class="joke-popup-body">
        <img src="assets/icons/small/error.png" alt="" width="24" height="24" />
        <span>${joke.body}</span>
      </div>
      <div class="joke-popup-btns">
        <button type="button" class="win-btn">${joke.btns[0]}</button>
        <button type="button" class="win-btn">${joke.btns[1]}</button>
      </div>
    `;

    const dismiss = () => pop.remove();
    pop.querySelector(".win-ctrl-close").addEventListener("click", dismiss);
    const [b1, b2] = pop.querySelectorAll(".joke-popup-btns button");
    b1.addEventListener("click", dismiss);
    b2.addEventListener("click", () => {
      dismiss();
      if (joke.btns[1] === "Sure!") summonNyanbert("Hey! Don't listen to Clippy! Keep System32!");
    });
    makeDraggable(pop, pop.querySelector("[data-drag-handle]"));
    layer.appendChild(pop);
    playSfx("error", 0.3);
  }

  document.getElementById("btn-spawn-error").addEventListener("click", spawnJokePopup);
  document.getElementById("btn-trigger-bsod").addEventListener("click", triggerBsod);

  const bsodOverlay = document.getElementById("bsod-overlay");
  function triggerBsod() {
    bsodOverlay.hidden = false;
    playSfx("shutdown", 0.4);
  }
  function closeBsod() {
    if (bsodOverlay.hidden) return;
    bsodOverlay.hidden = true;
    playSfx("term", 0.25);
  }
  document.getElementById("bsod-reboot").addEventListener("click", closeBsod);

  // --- Nyanbert Companion ---
  const nyanImg = document.getElementById("nyanbert-img");
  const nyanBubble = document.getElementById("nyanbert-bubble");
  const nyanText = document.getElementById("nyanbert-text");

  function summonNyanbert(customMsg = null) {
    const msg = customMsg || NYANBERT_TIPS[state.nyanTipIndex % NYANBERT_TIPS.length];
    if (!customMsg) state.nyanTipIndex += 1;
    nyanText.innerHTML = msg;
    nyanBubble.hidden = false;
    playSfx("nyanbert", 0.35);

    clearInterval(state.nyanTalkTimer);
    let ticks = 0;
    state.nyanTalkTimer = setInterval(() => {
      ticks += 1;
      nyanImg.src = ticks % 2 === 1 ? "assets/nyanbert/open.png" : "assets/nyanbert/close.png";
      if (ticks >= 6) {
        clearInterval(state.nyanTalkTimer);
        nyanImg.src = "assets/nyanbert/close.png";
      }
    }, 110);
  }

  document.getElementById("nyanbert-btn").addEventListener("click", () => summonNyanbert());
  document.getElementById("nyanbert-close-bubble").addEventListener("click", () => {
    nyanBubble.hidden = true;
  });

  // --- SIGNATURE ELEMENT: True 3D Handheld Tablet + Interactive Story Engine ---
  const SCRATCH_KEY = "parabolandust_tablet_scratch_v1";
  const STORY_INTRO_LINES = [
    "this is a story about ___",
    "he was a warrior in a long-gone country",
    "with no name... and no soul.",
    "his people hated him from blood to bone, and he was banished for a thousand years.",
    "an old friend told him about a place from which no one could return...",
    "and he went into Nowhere — to find a legendary artifact.",
  ];
  const STORY_RARE_LINES = [
    "this is a story about ___",
    "he heard about a legendary game with a wild and very original name... from an AD.",
    "he felt the intense StOOrYteLlIng. Then he saw the price... it was big...",
    "years later he saw it ON STEAM SALE and ran for his credit card.",
    "and this is how his adventure begun in Nowhere.",
  ];
  const FLAT_CALLS = [
    {
      id: "mom",
      name: "Mom",
      ring: "Incoming call: Mom  ([1] Answer  |  [2] Decline)",
      answer: "Mom: 'Hey, are you awake? I left soup by the door twenty minutes ago. Don't just stare at your screen all night.'",
      decline: "Sent to voicemail. (Mom) — The soup cools outside the locked door.",
    },
    {
      id: "dad",
      name: "Dad",
      ring: "Incoming call: Dad  ([1] Answer  |  [2] Decline)",
      answer: "Dad: 'Hey kid. Found my old winter coat in the hall closet—thought I lost it years ago. Call me back when you get some air.'",
      decline: "Sent to voicemail. (Dad) — Static hums from the CRT TV.",
    },
    {
      id: "friend",
      name: "Sam",
      ring: "Incoming call: Sam  ([1] Answer  |  [2] Decline)",
      answer: "Sam: 'Yo, still testing that weird DOS game? You've been online 19 hours straight. Come grab coffee, the sun actually came out.'",
      decline: "Sent to voicemail. (Sam) — Clock still reads 11:59 PM.",
    },
  ];
  const HOLO_NPCS = [
    {
      id: "arp",
      speaker: "HOLOGRAM // ARP",
      img: "assets/cast/arp_open.png",
      lines: [
        "ARP: Stop wasting time! Type something!",
        "ARP: Quit staring at the tablet. We're on the clock.",
        "ARP: Have you seen Gio? We got split up two rooms back.",
      ],
    },
    {
      id: "gio",
      speaker: "HOLOGRAM // GIO",
      img: "assets/cast/gio_open.png",
      lines: [
        "GIO: Hello?! Don't waste time! Press a key!",
        "GIO: Less daydreaming, more moving! Come on!",
        "GIO: If you find Arp, tell him to stop poking locked doors.",
      ],
    },
  ];

  const tabletDock = document.getElementById("tablet-dock");
  const tabletCard = document.getElementById("tablet-card");
  const tabletOutput = document.getElementById("tablet-output");
  const tabletChoiceBar = document.getElementById("tablet-choice-bar");
  const tabletInput = document.getElementById("tablet-input");
  const tabletPrompt = document.getElementById("tablet-prompt");
  const tabletBudget = document.getElementById("tablet-budget");
  const tabletMemoryPill = document.getElementById("tablet-memory-pill");
  const tabletFront = document.querySelector(".tablet-front");
  const tabletBack = document.querySelector(".tablet-back");
  const orbitBtn = document.getElementById("btn-tablet-orbit");
  const holoWrap = document.getElementById("tablet-holo");
  const holoImg = document.getElementById("holo-img");
  const holoSpeaker = document.getElementById("holo-speaker");
  const holoLine = document.getElementById("holo-line");

  const storyState = {
    memories: new Set(),
    nextChapterIdx: 0,
    callIdx: 0,
    pendingChoices: null, // array of { label, key, onPick }
    streamTimers: [],
    callLog: [],
    edMerged: false,
    holoTimer: null,
  };

  const tablet3D = {
    orbiting: false,
    dragging: false,
    rx: 10,
    ry: 0,
    dragStartX: 0,
    dragStartY: 0,
    dragOrigRx: 10,
    dragOrigRy: 0,
  };

  function applyTablet3D() {
    tabletDock.style.setProperty("--rx", `${tablet3D.rx.toFixed(1)}deg`);
    tabletDock.style.setProperty("--ry", `${tablet3D.ry.toFixed(1)}deg`);
  }
  applyTablet3D();

  // Gentle live mouse-parallax 3D tilt + glass specular glare when docked
  const prefersReducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  window.addEventListener("pointermove", (e) => {
    if (prefersReducedMotion || state.tabletHidden || tablet3D.orbiting || tabletDock.classList.contains("is-collapsed")) {
      return;
    }
    const rect = tabletDock.getBoundingClientRect();
    const cx = rect.left + rect.width / 2;
    const cy = rect.top + rect.height / 2;
    const nx = Math.max(-1, Math.min(1, (e.clientX - cx) / (window.innerWidth * 0.45)));
    const ny = Math.max(-1, Math.min(1, (e.clientY - cy) / (window.innerHeight * 0.45)));
    const baseY = state.tabletFlipped ? 180 : 0;
    tablet3D.rx = 10 - ny * 7;
    tablet3D.ry = baseY + nx * 11;
    tabletDock.style.setProperty("--glare-x", `${50 + nx * 35}%`);
    tabletDock.style.setProperty("--glare-y", `${28 + ny * 26}%`);
    applyTablet3D();
  });

  // Free 360° 3D Orbit Inspect Mode
  function setOrbitMode(enabled) {
    tablet3D.orbiting = enabled;
    tabletDock.classList.toggle("is-orbiting", enabled);
    orbitBtn.setAttribute("aria-pressed", String(enabled));
    orbitBtn.textContent = enabled ? "Dock 3D" : "3D Orbit";
    if (enabled) {
      tabletDock.classList.remove("is-collapsed", "is-hidden");
      tablet3D.rx = 16;
      tablet3D.ry = state.tabletFlipped ? 160 : -22;
      applyTablet3D();
      tabletPrint("3D Orbit active: drag the tablet casing to inspect all 6 faces!", "t-cyan");
    } else {
      tablet3D.rx = 10;
      tablet3D.ry = state.tabletFlipped ? 180 : 0;
      applyTablet3D();
    }
    playSfx("flip", 0.25);
  }
  orbitBtn.addEventListener("click", () => setOrbitMode(!tablet3D.orbiting));

  tabletCard.addEventListener("pointerdown", (e) => {
    if (!tablet3D.orbiting) return;
    if (e.target.closest("button, input, canvas")) return;
    tablet3D.dragging = true;
    tabletDock.classList.add("is-dragging");
    tablet3D.dragStartX = e.clientX;
    tablet3D.dragStartY = e.clientY;
    tablet3D.dragOrigRx = tablet3D.rx;
    tablet3D.dragOrigRy = tablet3D.ry;
    tabletCard.setPointerCapture(e.pointerId);
  });

  tabletCard.addEventListener("pointermove", (e) => {
    if (!tablet3D.dragging) return;
    const dx = e.clientX - tablet3D.dragStartX;
    const dy = e.clientY - tablet3D.dragStartY;
    tablet3D.ry = tablet3D.dragOrigRy + dx * 0.55;
    tablet3D.rx = Math.max(-75, Math.min(75, tablet3D.dragOrigRx - dy * 0.45));
    applyTablet3D();
  });

  const stopOrbitDrag = () => {
    tablet3D.dragging = false;
    tabletDock.classList.remove("is-dragging");
  };
  tabletCard.addEventListener("pointerup", stopOrbitDrag);
  tabletCard.addEventListener("pointercancel", stopOrbitDrag);

  // Fingertip 3D Spin Trick (@spin from Tablet3D.gd)
  function spinTablet() {
    tabletCard.classList.remove("is-spinning");
    void tabletCard.offsetWidth;
    tabletCard.classList.add("is-spinning");
    playSfx("flip", 0.4);
    tabletPrint("Spun tablet on one fingertip. Stylish, yet unproductive.", "t-cyan");
    setTimeout(() => tabletCard.classList.remove("is-spinning"), 1200);
  }
  document.getElementById("btn-tablet-spin").addEventListener("click", spinTablet);

  // Hologram Projector (@holo from Tablet3D.gd)
  function showHologram(preferredId = null, customLine = null) {
    const spec = preferredId
      ? HOLO_NPCS.find((n) => n.id === preferredId) || HOLO_NPCS[0]
      : HOLO_NPCS[Math.floor(Math.random() * HOLO_NPCS.length)];
    const line = customLine || spec.lines[Math.floor(Math.random() * spec.lines.length)];
    holoImg.src = spec.img;
    holoSpeaker.textContent = spec.speaker;
    holoLine.textContent = line;
    holoWrap.hidden = false;
    playSfx("nyanbert", 0.25);
    clearTimeout(storyState.holoTimer);
    storyState.holoTimer = setTimeout(() => {
      holoWrap.hidden = true;
    }, 6500);
  }
  document.getElementById("holo-close").addEventListener("click", () => {
    holoWrap.hidden = true;
  });

  // --- Interactive Story Helpers ---
  function clearStoryTimers() {
    storyState.streamTimers.forEach((t) => clearTimeout(t));
    storyState.streamTimers = [];
  }

  function updateMemoryPill() {
    const count = storyState.memories.size;
    const loopNum = count >= 4 ? "02" : "01";
    tabletMemoryPill.textContent = `LOOP #${loopNum} · MEM ${count}/4`;
  }

  function unlockMemory(id, title) {
    if (!storyState.memories.has(id)) {
      storyState.memories.add(id);
      updateMemoryPill();
      playSfx("pickup", 0.32);
      tabletPrint(`[MEMORY UNLOCKED ${storyState.memories.size}/4] ${title}`, "t-amber");
    }
  }

  function setChoices(choices) {
    storyState.pendingChoices = choices;
    tabletChoiceBar.innerHTML = "";
    if (!choices || !choices.length) {
      tabletChoiceBar.hidden = true;
      return;
    }
    choices.forEach((ch) => {
      const btn = document.createElement("button");
      btn.type = "button";
      btn.className = "t-choice-btn";
      btn.textContent = ch.label;
      btn.addEventListener("click", () => {
        setChoices(null);
        ch.onPick();
      });
      tabletChoiceBar.appendChild(btn);
    });
    tabletChoiceBar.hidden = false;
  }

  function streamStoryLines(lines, cls, onDone) {
    clearStoryTimers();
    const stepMs = prefersReducedMotion ? 10 : 420;
    lines.forEach((line, idx) => {
      const t = setTimeout(() => {
        tabletPrint(line, cls);
        if (idx === lines.length - 1 && onDone) onDone();
      }, idx * stepMs);
      storyState.streamTimers.push(t);
    });
  }

  function playStoryIntro(rare = false) {
    setChoices(null);
    const lines = rare ? STORY_RARE_LINES : STORY_INTRO_LINES;
    tabletPrint(rare ? "--- RARE INTRO TRANSMISSION ---" : "--- INTRO LOG // NOWHERE-DOS 95 ---", "t-cyan");
    streamStoryLines(lines, rare ? "t-amber" : "t-green", () => {
      unlockMemory("intro", "THE BANISHED STRANGER");
      setChoices([
        { label: "[1] Enter Small Flat", key: "1", onPick: () => playStoryFlat() },
        {
          label: rare ? "[2] Standard Intro" : "[2] Play Rare Intro",
          key: "2",
          onPick: () => playStoryIntro(!rare),
        },
      ]);
    });
  }

  function playStoryFlat() {
    clearStoryTimers();
    const call = FLAT_CALLS[storyState.callIdx % FLAT_CALLS.length];
    storyState.callIdx += 1;
    tabletPrint("--- FLATHUB3D // SMALL FLAT ---", "t-cyan");
    tabletPrint("The CRT hums. A fluorescent tube flickers over the stove. Your phone vibrates:", "t-muted");
    tabletPrint(call.ring, "t-amber");
    playSfx("term", 0.3);
    setChoices([
      {
        label: `[1] Answer ${call.name}`,
        key: "1",
        onPick: () => {
          tabletPrint(call.answer, "t-green");
          storyState.callLog.push(`Answered ${call.name}`);
          unlockMemory("flat", "THE SMALL FLAT (REAL WORLD ECHO)");
          setChoices([
            { label: "[1] Next Call", key: "1", onPick: () => playStoryFlat() },
            { label: "[2] Step into Corridor (Arp & Gio)", key: "2", onPick: () => playStoryPair() },
          ]);
        },
      },
      {
        label: `[2] Decline ${call.name}`,
        key: "2",
        onPick: () => {
          tabletPrint(call.decline, "t-red");
          storyState.callLog.push(`Declined ${call.name}`);
          unlockMemory("flat", "THE SMALL FLAT (VOICEMAIL)");
          setChoices([
            { label: "[1] Step into Corridor (Arp & Gio)", key: "1", onPick: () => playStoryPair() },
          ]);
        },
      },
    ]);
  }

  function playStoryPair() {
    clearStoryTimers();
    tabletPrint("--- FLOOR 01 // THE LOST PAIR ---", "t-cyan");
    showHologram("arp", "ARP: Hey! You have a working terminal! Have you seen Gio anywhere?!");
    streamStoryLines(
      [
        "Two inhabitants wander the shifting rooms searching for each other: Arp and Gio.",
        "Every door closes behind you — no way back, unless their logs intersect.",
      ],
      "t-green",
      () => {
        setChoices([
          {
            label: "[1] Ping Gio on Hologram",
            key: "1",
            onPick: () => {
              showHologram("gio", "GIO: Arp?! Follow the green terminal ping — don't trust the rabbit!");
              tabletPrint("Signal bridged! Arp and Gio spot each other across the Answer corridor.", "t-cyan");
              unlockMemory("pair", "THE LOST PAIR (ARP & GIO)");
              setChoices([
                { label: "[1] Run @edmerge Reunion", key: "1", onPick: () => triggerEdMerge() },
                { label: "[2] Continue to Ouroboros Loop", key: "2", onPick: () => playStoryLoop() },
              ]);
            },
          },
          {
            label: "[2] Run @edmerge Now",
            key: "2",
            onPick: () => triggerEdMerge(),
          },
        ]);
      }
    );
  }

  function triggerEdMerge() {
    storyState.edMerged = true;
    unlockMemory("pair", "THE LOST PAIR (ARP + GIO -> ED)");
    showHologram("arp", "ARP & GIO: Together again. Watch out for the Motherly Figure behind Floor 03.");
    tabletPrint("[@edmerge] Arp + Gio reunited. Their shared milestone unlocked the Answer Room!", "t-amber");
    setChoices([{ label: "[1] Open Floor 03: Ouroboros", key: "1", onPick: () => playStoryLoop() }]);
  }

  function playStoryLoop() {
    clearStoryTimers();
    tabletPrint("--- FLOOR 03 // OUROBOROS & EMMA ---", "t-cyan");
    streamStoryLines(
      [
        "PURVEYOR: 'Every loop ends in death, victory, or a crack in the wallpaper.'",
        "PURVEYOR: 'Your scratches on the back of that tablet? They survive the reset at 20% opacity.'",
        "Ahead lies the Answer Room — and Emma, the Motherly Figure who resolves the pair's story.",
      ],
      "t-amber",
      () => {
        unlockMemory("loop", "OUROBOROS LOOP & MOTHERLY FIGURE");
        openApp("bosses");
        document.querySelector('[data-boss-tab="cast"]')?.click();
        setChoices([
          { label: "[1] Flip Tablet & Leave a Loop Note", key: "1", onPick: () => flipTablet() },
          { label: "[2] Fight Win95 BSOD", key: "2", onPick: () => { document.querySelector('[data-boss-tab="arena"]')?.click(); } },
        ]);
      }
    );
  }

  function playNextStoryChapter() {
    const runners = [playStoryIntro, playStoryFlat, playStoryPair, playStoryLoop];
    const fn = runners[storyState.nextChapterIdx % runners.length];
    storyState.nextChapterIdx += 1;
    fn();
  }
  document.getElementById("btn-tablet-story").addEventListener("click", playNextStoryChapter);

  // --- Back-of-Tablet Freehand Scratch Canvas (from TabletBackCanvas.gd) ---
  const scratchCanvas = document.getElementById("tablet-scratch-canvas");
  const scratchCtx = scratchCanvas.getContext("2d");
  let scratching = false;
  let lastWriteSfx = 0;

  function loadScratchDrawing() {
    try {
      const saved = localStorage.getItem(SCRATCH_KEY);
      if (!saved) return;
      const img = new Image();
      img.onload = () => scratchCtx.drawImage(img, 0, 0, scratchCanvas.width, scratchCanvas.height);
      img.src = saved;
    } catch (_) {}
  }
  loadScratchDrawing();

  function canvasPoint(e) {
    const rect = scratchCanvas.getBoundingClientRect();
    return {
      x: ((e.clientX - rect.left) / rect.width) * scratchCanvas.width,
      y: ((e.clientY - rect.top) / rect.height) * scratchCanvas.height,
    };
  }

  scratchCanvas.addEventListener("pointerdown", (e) => {
    scratching = true;
    const pt = canvasPoint(e);
    scratchCtx.strokeStyle = "#0e1014";
    scratchCtx.lineWidth = 2.2;
    scratchCtx.lineCap = "round";
    scratchCtx.lineJoin = "round";
    scratchCtx.beginPath();
    scratchCtx.moveTo(pt.x, pt.y);
    scratchCanvas.setPointerCapture(e.pointerId);
  });

  scratchCanvas.addEventListener("pointermove", (e) => {
    if (!scratching) return;
    const pt = canvasPoint(e);
    scratchCtx.lineTo(pt.x, pt.y);
    scratchCtx.stroke();
    const now = performance.now();
    if (now - lastWriteSfx > 220) {
      lastWriteSfx = now;
      playSfx("write", 0.2);
    }
  });

  const endScratch = () => {
    if (!scratching) return;
    scratching = false;
    try {
      localStorage.setItem(SCRATCH_KEY, scratchCanvas.toDataURL("image/png"));
    } catch (_) {}
  };
  scratchCanvas.addEventListener("pointerup", endScratch);
  scratchCanvas.addEventListener("pointercancel", endScratch);

  document.getElementById("btn-scratch-clear").addEventListener("click", () => {
    scratchCtx.clearRect(0, 0, scratchCanvas.width, scratchCanvas.height);
    try {
      localStorage.removeItem(SCRATCH_KEY);
    } catch (_) {}
    playSfx("term", 0.2);
  });

  function tabletPrint(text, cls = "t-green") {
    const div = document.createElement("div");
    div.className = `t-line ${cls}`;
    div.textContent = text;
    tabletOutput.appendChild(div);
    tabletOutput.scrollTop = tabletOutput.scrollHeight;
  }

  function updateBudgetUI() {
    const nonSpace = tabletInput.value.replace(/\s+/g, "").length;
    if (state.sudoUnlocked) {
      tabletBudget.textContent = "SUDO";
      tabletPrompt.classList.remove("is-over");
      return;
    }
    const rem = CHAR_LIMIT - nonSpace;
    tabletBudget.textContent = String(rem);
    tabletPrompt.classList.toggle("is-over", rem < 0);
  }

  function vibrateTablet() {
    tabletCard.classList.remove("is-vibrate");
    void tabletCard.offsetWidth;
    tabletCard.classList.add("is-vibrate");
  }

  function flipTablet() {
    state.tabletFlipped = !state.tabletFlipped;
    tabletCard.classList.toggle("is-flipped", state.tabletFlipped);
    tablet3D.ry = state.tabletFlipped ? 180 : 0;
    tablet3D.rx = 8;
    applyTablet3D();
    tabletFront.setAttribute("aria-hidden", String(state.tabletFlipped));
    tabletBack.setAttribute("aria-hidden", String(!state.tabletFlipped));
    playSfx("flip", 0.38);
  }

  function syncTabletTuckedClass() {
    const tucked = state.tabletHidden || tabletDock.classList.contains("is-collapsed");
    document.documentElement.classList.toggle("tablet-tucked", tucked);
  }

  function toggleTabletVisibility() {
    state.tabletHidden = !state.tabletHidden;
    tabletDock.classList.toggle("is-hidden", state.tabletHidden);
    syncTabletTuckedClass();
    playSfx("term", 0.2);
  }

  function stepRoom(dir) {
    const curIdx = Math.max(0, APP_ORDER.indexOf(state.activeApp || "game"));
    const nextApp = APP_ORDER[(curIdx + dir + APP_ORDER.length) % APP_ORDER.length];
    openApp(nextApp);
    tabletPrint(`Entered /${nextApp} (${windows.get(nextApp).dataset.title}).`, "t-green");
  }

  // Persistent Back-of-Tablet Notes
  function loadNotes() {
    try {
      const saved = JSON.parse(localStorage.getItem(NOTES_KEY) || "[]");
      return Array.isArray(saved) && saved.length
        ? saved
        : ["Do not trust the cute rabbit.", "Remember to press F on !"];
    } catch (_) {
      return ["Do not trust the cute rabbit."];
    }
  }

  function saveNotes(notes) {
    try {
      localStorage.setItem(NOTES_KEY, JSON.stringify(notes.slice(-8)));
    } catch (_) {}
  }

  function renderNotes() {
    const list = document.getElementById("tablet-notes-list");
    list.innerHTML = "";
    loadNotes().forEach((txt) => {
      const li = document.createElement("li");
      li.textContent = txt;
      list.appendChild(li);
    });
  }

  function addNote(text) {
    const clean = text.trim();
    if (!clean) return;
    const notes = loadNotes();
    notes.push(clean);
    saveNotes(notes);
    renderNotes();
    playSfx("pickup", 0.3);
  }

  document.getElementById("tablet-note-form").addEventListener("submit", (e) => {
    e.preventDefault();
    const inp = document.getElementById("tablet-note-input");
    addNote(inp.value);
    inp.value = "";
  });
  renderNotes();

  function runTabletCommand(raw) {
    const trimmed = raw.trim();
    if (!trimmed) return;

    // Numeric choice shortcuts during active story beats
    if (storyState.pendingChoices && (trimmed === "1" || trimmed === "2")) {
      const pick = storyState.pendingChoices.find((c) => c.key === trimmed);
      if (pick) {
        tabletPrint(`user$> ${trimmed}`, "t-muted");
        setChoices(null);
        pick.onPick();
        return;
      }
    }

    const nonSpace = trimmed.replace(/\s+/g, "").length;
    if (!state.sudoUnlocked && nonSpace > CHAR_LIMIT) {
      vibrateTablet();
      playSfx("error", 0.35);
      tabletPrint(`Over 30-char limit! Remove ${nonSpace - CHAR_LIMIT} chars (spaces free).`, "t-red");
      return;
    }

    state.cmdHistory.push(trimmed);
    state.cmdHistoryIdx = state.cmdHistory.length;
    tabletPrint(`user$> ${trimmed}`, "t-muted");

    const lower = trimmed.toLowerCase();
    const cleanPipe = lower.replace(/;$/, "").trim();

    if (cleanPipe === "clear" || cleanPipe === "cls") {
      tabletOutput.innerHTML = "";
      setChoices(null);
      return;
    }

    if (cleanPipe === "help" || cleanPipe === "s") {
      tabletPrint("Story: story | story intro | story rare | story flat | story pair | story loop | @edmerge | st -m", "t-amber");
      tabletPrint("3D/Nav: @flip | @spin | @holo | ls | look | open <game|bosses|music|readme|download|bios|trash>", "t-green");
      return;
    }

    if (cleanPipe === "story") {
      playNextStoryChapter();
      return;
    }
    if (cleanPipe === "story intro" || cleanPipe === "@intro") {
      playStoryIntro(false);
      return;
    }
    if (cleanPipe === "story rare" || cleanPipe === "@rareintro") {
      playStoryIntro(true);
      return;
    }
    if (cleanPipe === "story flat" || cleanPipe === "@flat") {
      playStoryFlat();
      return;
    }
    if (cleanPipe === "story pair" || cleanPipe === "talk arp" || cleanPipe === "talk gio") {
      playStoryPair();
      return;
    }
    if (cleanPipe === "story loop") {
      playStoryLoop();
      return;
    }
    if (cleanPipe === "@edmerge") {
      triggerEdMerge();
      return;
    }
    if (cleanPipe === "@holo" || cleanPipe === "holo") {
      showHologram();
      tabletPrint("Projected hologram above tablet.", "t-cyan");
      return;
    }
    if (cleanPipe === "@spin" || cleanPipe === "spin") {
      spinTablet();
      return;
    }
    if (cleanPipe === "st -m" || cleanPipe === "st") {
      const memList = [...storyState.memories].join(", ") || "none yet (run 'story')";
      const calls = storyState.callLog.slice(-3).join(" | ") || "no calls answered";
      tabletPrint(`CROSS-LOOP MEMORY (${storyState.memories.size}/4): ${memList}`, "t-amber");
      tabletPrint(`FLAT CALLS: ${calls} | ED REUNION: ${storyState.edMerged ? "YES" : "NO"}`, "t-cyan");
      return;
    }

    if (cleanPipe === "ls" || cleanPipe === "ls /logs") {
      tabletPrint("/game  /bosses  /music  /readme  /download  /bios  /trash  /logs(story)", "t-green");
      return;
    }

    if (cleanPipe === "look") {
      const cur = state.activeApp ? windows.get(state.activeApp).dataset.title : "Desktop";
      tabletPrint(`Active room: ${cur}. Memory fragments: ${storyState.memories.size}/4. Tablet is 3D-ready.`, "t-green");
      return;
    }

    if (cleanPipe === "next" || cleanPipe === "enter right" || cleanPipe === "enter forward") {
      stepRoom(1);
      return;
    }

    if (cleanPipe === "prev" || cleanPipe === "enter left") {
      stepRoom(-1);
      return;
    }

    if (cleanPipe === "@flip" || cleanPipe === "flip") {
      flipTablet();
      tabletPrint("Flipped 3D tablet casing (scratch canvas active on back).", "t-amber");
      return;
    }

    if (cleanPipe === "call nyanbert" || cleanPipe === "nyanbert") {
      summonNyanbert();
      tabletPrint("Nyanbert appeared with a hint!", "t-green");
      return;
    }

    if (cleanPipe === "bios" || cleanPipe === "@bios") {
      openApp("bios");
      tabletPrint("Opened BIOS.CFG (F10).", "t-green");
      return;
    }

    if (cleanPipe === "00220011") {
      unlockSudo();
      return;
    }

    if (cleanPipe.startsWith("note ")) {
      const text = trimmed.slice(5);
      addNote(text);
      tabletPrint(`Saved note to back of tablet: "${text.trim()}"`, "t-amber");
      return;
    }

    if (cleanPipe.startsWith("theme ")) {
      const arg = cleanPipe.split(/\s+/)[1];
      const map = { "95": "win95", win95: "win95", "98": "win98", win98: "win98", xp: "winxp", winxp: "winxp" };
      if (map[arg]) {
        setOsTheme(map[arg]);
        tabletPrint(`Escalated OS visual tier to ${map[arg].toUpperCase()}.`, "t-green");
      } else {
        tabletPrint("Usage: theme 95 | theme 98 | theme xp", "t-red");
      }
      return;
    }

    if (cleanPipe.startsWith("music")) {
      openApp("music");
      const arg = cleanPipe.split(/\s+/)[1] || "play";
      if (arg === "stop") {
        stopTrack();
        tabletPrint("Jukebox stopped.", "t-muted");
      } else if (arg === "next") {
        loadTrack(state.trackIndex + 1, true);
        tabletPrint(`Playing ${TRACKS[state.trackIndex].label}`, "t-green");
      } else {
        playTrack();
        tabletPrint(`Playing ${TRACKS[state.trackIndex].label}`, "t-green");
      }
      return;
    }

    // Open / Enter app commands
    const openMatch = cleanPipe.match(/^(?:open|enter|cd|goto|cat)\s+([a-z0-9_.-]+)$/);
    if (openMatch) {
      const alias = openMatch[1].replace(/^\//, "").replace(/\.(exe|sys|ogg|txt|url|cfg|bin)$/, "");
      const aliasMap = {
        parabolan: "game",
        home: "game",
        game: "game",
        boss: "bosses",
        bosses: "bosses",
        cast: "bosses",
        ost: "music",
        jukebox: "music",
        music: "music",
        lore: "readme",
        readme: "readme",
        dl: "download",
        releases: "download",
        download: "download",
        settings: "bios",
        bios: "bios",
        bin: "trash",
        trash: "trash",
      };
      const target = aliasMap[alias];
      if (target && openApp(target)) {
        tabletPrint(`Opened ${windows.get(target).dataset.title}.`, "t-green");
        return;
      }
    }

    // Combat commands routed directly to BOSSES.SYS
    if (/\b(atk|attack|foc|drn|swp|brk|pry)\b/.test(cleanPipe) && !cleanPipe.startsWith("sudo")) {
      openApp("bosses");
      const hasFoc = /\bfoc\b/.test(cleanPipe);
      const dmg = hasFoc ? 45 : 25;
      damageActiveBoss(dmg, cleanPipe);
      tabletPrint(`Executed "${cleanPipe}" -> ${dmg} DMG on ${BOSSES[state.activeBoss].label}!`, "t-green");
      return;
    }

    // Sudo commands
    if (cleanPipe.startsWith("sudo")) {
      if (!state.sudoUnlocked) {
        vibrateTablet();
        playSfx("error", 0.35);
        tabletPrint("Permission denied: user is not in sudoers. Check @flip + BIOS.", "t-red");
        return;
      }
      if (cleanPipe.includes("bsod")) {
        triggerBsod();
        return;
      }
      if (cleanPipe.includes("kill")) {
        openApp("bosses");
        damageActiveBoss(999, "sudo kill");
        tabletPrint("SUDO KILL executed.", "t-amber");
        return;
      }
      spawnJokePopup();
      tabletPrint("SUDO executed anomaly popup.", "t-amber");
      return;
    }

    vibrateTablet();
    playSfx("error", 0.3);
    tabletPrint(`Unknown command "${trimmed}". Type "help" or click a story chip below.`, "t-red");
  }

  document.getElementById("tablet-form").addEventListener("submit", (e) => {
    e.preventDefault();
    runTabletCommand(tabletInput.value);
    tabletInput.value = "";
    updateBudgetUI();
  });

  tabletInput.addEventListener("input", updateBudgetUI);
  tabletInput.addEventListener("keydown", (e) => {
    if (e.key === "ArrowUp" && state.cmdHistory.length) {
      e.preventDefault();
      state.cmdHistoryIdx = Math.max(0, state.cmdHistoryIdx - 1);
      tabletInput.value = state.cmdHistory[state.cmdHistoryIdx] || "";
      updateBudgetUI();
    } else if (e.key === "ArrowDown" && state.cmdHistory.length) {
      e.preventDefault();
      state.cmdHistoryIdx = Math.min(state.cmdHistory.length, state.cmdHistoryIdx + 1);
      tabletInput.value = state.cmdHistory[state.cmdHistoryIdx] || "";
      updateBudgetUI();
    }
  });

  document.querySelectorAll(".t-chip").forEach((chip) => {
    chip.addEventListener("click", () => {
      runTabletCommand(chip.dataset.cmd);
      tabletInput.focus();
    });
  });

  document.getElementById("btn-tablet-flip").addEventListener("click", flipTablet);
  document.getElementById("btn-tablet-flip-back").addEventListener("click", flipTablet);
  document.getElementById("btn-tablet-prev").addEventListener("click", () => stepRoom(-1));
  document.getElementById("btn-tablet-next").addEventListener("click", () => stepRoom(1));

  const collapseBtn = document.getElementById("btn-tablet-collapse");
  collapseBtn.addEventListener("click", () => {
    if (tablet3D.orbiting) setOrbitMode(false);
    const collapsed = tabletDock.classList.toggle("is-collapsed");
    collapseBtn.setAttribute("aria-expanded", String(!collapsed));
    collapseBtn.textContent = collapsed ? "^" : "_";
    syncTabletTuckedClass();
    playSfx("term", 0.2);
  });

  document.getElementById("tray-tablet-btn").addEventListener("click", toggleTabletVisibility);
  document.getElementById("hero-focus-tablet").addEventListener("click", () => {
    state.tabletHidden = false;
    tabletDock.classList.remove("is-hidden", "is-collapsed");
    collapseBtn.setAttribute("aria-expanded", "true");
    collapseBtn.textContent = "_";
    syncTabletTuckedClass();
    if (state.tabletFlipped) flipTablet();
    tabletInput.focus();
  });

  // --- Global Keyboard Shortcuts (F10 BIOS, Escape, F Parry in Bosses) ---
  window.addEventListener("keydown", (e) => {
    if (!bsodOverlay.hidden) {
      e.preventDefault();
      closeBsod();
      return;
    }
    if (e.key === "F10") {
      e.preventDefault();
      openApp("bios");
    } else if (e.key === "Escape") {
      closeStartMenu();
      if (tablet3D.orbiting) setOrbitMode(false);
    } else if (
      (e.key === "f" || e.key === "F") &&
      state.activeApp === "bosses" &&
      document.activeElement.tagName !== "INPUT"
    ) {
      parryActiveBoss();
    }
  });

  // --- Cursed / Real Clock ---
  const clockEl = document.getElementById("tray-clock");
  function updateClock() {
    if (state.cursedClock) {
      clockEl.textContent = "11:59 PM";
    } else {
      clockEl.textContent = new Date().toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
    }
  }
  clockEl.addEventListener("click", () => {
    state.cursedClock = !state.cursedClock;
    updateClock();
    playSfx("term", 0.2);
  });
  setInterval(updateClock, 15000);
  updateClock();

  // Init
  renderTaskbar();
  renderBossUI();
  initBoot();
})();
