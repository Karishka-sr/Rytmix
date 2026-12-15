/* Rytmix — ритм-игра в стиле osu! (iOS). Движок на Canvas. */
(() => {
  "use strict";

  const $ = (id) => document.getElementById(id);
  const canvas = $("game-canvas");
  const ctx = canvas.getContext("2d");
  const bgm = $("bgm");

  const WIN = { perfect: 50, good: 100, meh: 160 }; // мс
  const COLORS = ["#22d3ee", "#a78bfa", "#f472b6", "#4ade80"];
  const STORE_KEY = "rytmix_ios_save_v1";

  const screen = {
    menu: $("screen-menu"), tutorial: $("screen-tutorial"),
    settings: $("screen-settings"), game: $("screen-game"),
    results: $("screen-results"),
  };
  const show = (name) => {
    Object.values(screen).forEach((s) => s.classList.remove("active"));
    screen[name].classList.add("active");
  };

  /* ---------------- настройки ---------------- */
  const settings = Object.assign(
    { offset: 0, approach: 750, seenTutorial: false },
    (() => { try { return JSON.parse(localStorage.getItem(STORE_KEY) || "{}"); } catch { return {}; } })()
  );
  const saveSettings = () => {
    try { localStorage.setItem(STORE_KEY, JSON.stringify(settings)); } catch {}
  };

  /* ---------------- рекорды ---------------- */
  let best = (() => { try { return JSON.parse(localStorage.getItem(STORE_KEY + "_best") || "{}"); } catch { return {}; } })();
  const saveBest = () => { try { localStorage.setItem(STORE_KEY + "_best", JSON.stringify(best)); } catch {} };
  const mapMeta = (m) => {
    const b = best[m.id];
    if (!b) return "";
    return `Рекорд: ${b.acc.toFixed(2)}% · ${b.rank}`;
  };

  // ---------- экран меню ----------
  function buildMenu() {
    const list = $("song-list");
    list.innerHTML = "";
    RYTMIX_MAPS.forEach((m, i) => {
      const el = document.createElement("div");
      el.className = "song";
      const nm = (i + 1).toString().padStart(2, "0");
      el.innerHTML =
        `<div class="art">${nm}</div>` +
        `<div class="meta"><div class="title">${esc(m.title)}</div>` +
        `<div class="artist">${esc(m.artist)}</div>` +
        `<div class="best">${esc(mapMeta(m))}</div></div>` +
        `<div class="rank-badge">${best[m.id] ? best[m.id].rank : "▶"}</div>`;
      el.addEventListener("click", () => startSong(i));
      list.appendChild(el);
    });
  }
  const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));

  /* ---------------- игровой движок ---------------- */
  let game = null;

  function startSong(index) {
    const m = RYTMIX_MAPS[index];
    game = {
      map: m, index,
      notes: m.notes.map(([t, lane, hold]) => ({
        time: t, lane, hold,
        endTime: t + hold,
        state: "pending",      // pending | holding | done
        kind: null, error: 0,  // perfect | good | meh | miss
        touchId: null,
      })),
      score: 0, combo: 0, maxCombo: 0, total: m.notes.length,
      counts: { perfect: 0, good: 0, meh: 0, miss: 0, done: 0 },
      state: "countdown",      // countdown | play | done
      countdown: 4, clock: null, startClock: null, finished: false,
      popup: [], particles: [],
      povHit: null, povUntil: 0,
      holdTouches: {},          // touchId -> note
      lanes: [],
    };
    // колбэки ввода разрешены только во время игры
    show("game");
    $("hud-title").textContent = `${m.title} — ${m.artist}`;
    $("hud-num").textContent = `0 / ${game.total}`;
    $("hud-score").textContent = "0";
    $("hud-combo").textContent = "x0";
    $("btn-pause").style.display = "block";
    layout();
    bgm.src = m.audio;
    bgm.currentTime = 0;
    const cd = $("countdown");
    cd.classList.add("show");
    game.countdown = 4;
    tickCountdown();
  }

  function tickCountdown() {
    const cd = $("countdown");
    game.countdown -= 1;
    if (game.countdown > 0) {
      cd.textContent = game.countdown;
      setTimeout(tickCountdown, 700);
      return;
    }
    cd.textContent = "GO!";
    setTimeout(() => {
      cd.classList.remove("show");
      if (game) {
        game.state = "play";
        game.startClock = performance.now();
        playAudio();
      }
    }, 300);
  }

  function playAudio() {
    const p = bgm.play();
    if (p && p.catch) p.catch(() => {
      // если аудио не открылось — играем по таймеру
      game.audioFallback = true;
    });
  }

  function gameClock() {
    if (!game) return 0;
    if (game.audioFallback || bgm.paused || bgm.currentTime === 0 && game.state === "play" && performance.now() - game.startClock > 400) {
      return performance.now() - game.startClock + game.map.offset;
    }
    return bgm.currentTime * 1000 + game.map.offset;
  }

  /* ---------- расстановка ---------- */
  function layout() {
    const dpr = Math.min(window.devicePixelRatio || 1, 3);
    const w = window.innerWidth, h = window.innerHeight;
    canvas.width = Math.round(w * dpr);
    canvas.height = Math.round(h * dpr);
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    const hudH = 88;
    const gameTop = hudH;
    const margin = w * 0.05;
    const laneW = (w - margin * 2) / 4;
    game.lanes = [0, 1, 2, 3].map((i) => {
      const x = margin + i * laneW;
      return { i, x, w: laneW, cx: x + laneW / 2 };
    });
    game.playTop = gameTop + 8;
    game.playBottom = h - 24;
    game.hitLine = h - 70;
    game.dpr = dpr;
  }

  /* ---------- судейство ---------- */
  function judgeKind(error) {
    const a = Math.abs(error);
    if (a <= WIN.perfect) return "perfect";
    if (a <= WIN.good) return "good";
    if (a <= WIN.meh) return "meh";
    return "miss";
  }

  function finalize(note, kind) {
    const g = game;
    note.state = "done";
    note.kind = kind;
    g.counts.done++;
    g.counts[kind]++;
    if (kind === "miss") {
      g.combo = 0;
    } else {
      const base = { perfect: 300, good: 100, meh: 50 }[kind];
      g.score += base + Math.round(base * g.combo * 0.02);
      g.combo++;
      if (g.combo > g.maxCombo) g.maxCombo = g.combo;
      spawnPopup(kind, note);
    }
    $("hud-num").textContent = `${g.counts.done} / ${g.total}`;
    $("hud-score").textContent = g.score;
    $("hud-combo").textContent = `x${g.combo}`;
    // эффект ударной волны у линии хита
    g.povHit = { t: performance.now(), lane: note.lane, kind };
  }

  /* ---------- клики / касания ---------- */
  function tapLane(lane, touchId) {
    const g = game;
    if (!g || g.state !== "play") return;
    const now = gameClock();
    // сначала проверим, не держим ли мы что-то в этой дорожке
    let bestNote = null, bestErr = 1e9;
    for (const n of g.notes) {
      if (n.state !== "pending") continue;
      if (n.lane !== lane) continue;
      const err = now - n.time;
      if (Math.abs(err) <= WIN.meh && Math.abs(err) < bestErr) {
        bestNote = n; bestErr = err;
      }
    }
    if (!bestNote) return;
    const kind = judgeKind(bestErr);
    const n = bestNote;
    if (n.hold > 0) {
      // попадание по началу холда
      n.state = "holding";
      n.kind = kind;
      n.touchId = touchId;
      const g2 = game;
      g2.holdTouches[touchId] = n;
      spawnPopup(kind, n);
      $("hud-combo").textContent = `x${g2.combo}`;
    } else {
      finalize(n, kind);
    }
  }

  function touchMoved(touchId, x) {
    const g = game;
    if (!g) return;
    const n = g.holdTouches[touchId];
    if (!n) return;
    // если палец уехал далеко из дорожки — холд ломается (только если прошло мало времени)
    const lane = laneFromX(x);
    if (lane !== n.lane) {
      breakHold(n);
    }
  }

  function touchEnded(touchId) {
    const g = game;
    if (!g) return;
    const n = g.holdTouches[touchId];
    if (n) {
      delete g.holdTouches[touchId];
      const now = gameClock();
      if (now < n.endTime - 40) {
        // отпустили раньше конца — холд сломан
        finalizeBroken(n);
      } else {
        finalize(n, n.kind === "meh" ? "meh" : n.kind);
      }
    }
  }

  function finalizeBroken(n) {
    finalize(n, "miss");
    spawnPopup("miss", n);
  }

  function breakHold(n) {
    const g = game;
    if (n.state !== "holding") return;
    if (n.touchId != null) delete g.holdTouches[n.touchId];
    finalizeBroken(n);
  }

  /* ---------- рендер ---------- */
  function beatPulse(now) {
    const m = game.map;
    if (!m.bpm) return 1;
    const beat = 60000 / m.bpm;
    const phase = (now / beat) % 1;
    return 1 + Math.max(0, Math.sin(phase * Math.PI) * 0.05);
  }

  function draw() {
    const now = performance.now();
    const t = gameClock();
    const g = game;
    const W = window.innerWidth, H = window.innerHeight;
    ctx.clearRect(0, 0, W, H);

    // фон
    const pulse = beatPulse(t);
    const grad = ctx.createLinearGradient(0, 0, 0, H);
    grad.addColorStop(0, "#08041a");
    grad.addColorStop(1, "#10062b");
    ctx.fillStyle = grad;
    ctx.fillRect(0, 0, W, H);

    // неоновая сетка
    ctx.strokeStyle = "rgba(124,58,237,0.10)";
    ctx.lineWidth = 1;
    const step = 46;
    for (let x = (t * 0.02) % step; x < W; x += step) { ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x, H); ctx.stroke(); }
    for (let y = (t * 0.03) % step; y < H; y += step) { ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(W, y); ctx.stroke(); }

    // дорожки
    const lanes = g.lanes;
    const laneBg = "rgba(255,255,255,0.025)";
    ctx.fillStyle = laneBg;
    lanes.forEach((l) => { ctx.fillRect(l.x, g.playTop, l.w, g.hitLine - g.playTop); });
    lanes.forEach((l, i) => {
      ctx.strokeStyle = i === 0 || i === 3 ? "rgba(255,255,255,0.14)" : "rgba(255,255,255,0.06)";
      ctx.lineWidth = i === 0 || i === 3 ? 2 : 1;
      ctx.beginPath(); ctx.moveTo(l.x, g.playTop); ctx.lineTo(l.x, g.hitLine); ctx.stroke();
    });
    // линия хита
    ctx.save();
    ctx.strokeStyle = "#fff"; ctx.lineWidth = 2;
    ctx.shadowColor = "#7c3aed"; ctx.shadowBlur = 14 * pulse;
    ctx.beginPath();
    ctx.moveTo(marginX(), g.hitLine);
    ctx.lineTo(W - marginX(), g.hitLine);
    ctx.stroke();
    ctx.restore();

    function marginX() { return W * 0.05; }

    // ноты
    const approach = settings.approach;
    for (const n of g.notes) {
      if (n.state === "done") continue;
      const lane = lanes[n.lane];
      // позиция: 1.0 у линии хита в момент нажатия, 0.0 в момент появления
      const rel = n.state === "holding" ? 1 : clamp01((n.time - t) / approach);
      if (rel <= -0.12 && n.state === "pending") {
        // проехали слишком далеко — промах (штатно обрабатывается в апдейте)
        continue;
      }
      const y = g.playTop + (g.hitLine - g.playTop) * (1 - rel);
      const r = Math.min(lane.w * 0.34, 30) * pulse;
      const col = COLORS[n.lane];
      if (n.hold > 0) {
        // тело холда
        const bodyTop = g.hitLine;
        const bodyBottom = g.playTop + (g.hitLine - g.playTop) * clamp01((n.endTime - t) / approach);
        if (n.state === "holding") {
          ctx.fillStyle = hexA(col, t, n.time, n.endTime); // rgba по времени
          ctx.globalAlpha = 0.5;
          ctx.fillRect(lane.x + lane.w * 0.22, bodyBottom, lane.w * 0.56, bodyTop - bodyBottom);
          ctx.globalAlpha = 1;
        }
        ctx.strokeStyle = hexA(col, t, n.time, n.endTime, 0.8);
        ctx.lineWidth = 2;
        ctx.strokeRect(lane.x + lane.w * 0.22, bodyBottom, lane.w * 0.56, bodyTop - bodyBottom);
      }
      if (n.state === "holding" || rel >= 0) {
        // круг с кольцом сближения
        const ringR = r * (1 + rel * 2.4);
        ctx.globalAlpha = 0.9;
        ctx.strokeStyle = col;
        ctx.lineWidth = 2;
        ctx.beginPath(); ctx.arc(lane.cx, y, ringR, 0, Math.PI * 2); ctx.stroke();
        ctx.strokeStyle = hexA(col, t, n.time, n.endTime, 0.9);
        ctx.lineWidth = 3;
        ctx.beginPath(); ctx.arc(lane.cx, y, r, 0, Math.PI * 2); ctx.stroke();
        ctx.globalAlpha = 0.22;
        ctx.fillStyle = col;
        ctx.beginPath(); ctx.arc(lane.cx, y, r, 0, Math.PI * 2); ctx.fill();
        ctx.globalAlpha = 1;
      }
    }

    // ударная волна
    for (const key in g.holdTouches) {
      const n = g.holdTouches[key];
      const lane = lanes[n.lane];
      ctx.strokeStyle = COLORS[n.lane];
      ctx.lineWidth = 3;
      ctx.beginPath(); ctx.arc(lane.cx, g.hitLine, 26 + Math.abs(Math.sin(t * 0.02)) * 8, 0, Math.PI * 2); ctx.stroke();
    }

    // частицы
    g.particles = g.particles.filter((p) => now - p.born < p.life);
    for (const p of g.particles) {
      const k = (now - p.born) / p.life;
      ctx.globalAlpha = 1 - k;
      ctx.fillStyle = p.col;
      ctx.beginPath();
      ctx.arc(p.x, p.y + p.vy * k * p.life * 0.001, p.r * (1 - k), 0, Math.PI * 2);
      ctx.fill();
      ctx.globalAlpha = 1;
    }

    // всплывающие тексты (300/100/50/MISS)
    g.popup = g.popup.filter((p) => now - p.born < p.life);
    for (const p of g.popup) {
      const k = (now - p.born) / p.life;
      ctx.globalAlpha = 1 - k * k;
      ctx.font = `800 ${Math.round(26 + (1 - k) * 12)}px system-ui, sans-serif`;
      ctx.textAlign = "center";
      ctx.fillStyle = p.col;
      ctx.shadowColor = p.col; ctx.shadowBlur = 18;
      ctx.fillText(p.text, p.x, p.y - k * 46);
      ctx.shadowBlur = 0;
    }
    ctx.globalAlpha = 1;

    if (g.state === "play" || g.state === "done") {
      updateMisses(t, now);
      checkEnd(t);
    }
  }

  const clamp01 = (v) => Math.max(0, Math.min(1, v));

  function hexA(hex, t, time, endTime, a) {
    const col = hexToRgb(hex);
    // затухание к концу холда
    const fade = endTime && t > endTime - 150 ? Math.max(0.3, (endTime - t) / 150) : 1;
    return `rgba(${col.r},${col.g},${col.b},${(a ?? 1) * fade})`;
  }

  function hexToRgb(hex) {
    const v = parseInt(hex.slice(1), 16);
    return { r: (v >> 16) & 255, g: (v >> 8) & 255, b: v & 255 };
  }

  function updateMisses(t, now) {
    const g = game;
    for (const n of g.notes) {
      if (n.state !== "pending") continue;
      if (t - n.time > WIN.meh) {
        finalize(n, "miss");
        spawnPopup("miss", n);
      }
    }
    // холд, который держат до конца, завершаем автоматически
    for (const n of g.notes) {
      if (n.state === "holding" && t >= n.endTime) {
        if (n.touchId != null) delete g.holdTouches[n.touchId];
        finalize(n, n.kind === "meh" ? "meh" : n.kind);
      }
    }
  }

  function checkEnd(t) {
    const g = game;
    if (g.state === "done" || g.finished) return;
    const last = g.notes.length ? g.notes[g.notes.length - 1] : null;
    const audioDur = (bgm.duration && isFinite(bgm.duration) ? bgm.duration * 1000 : 0);
    const lenFallback = g.map.length || (last ? last.endTime + 1500 : 1);
    const audioEnd = audioDur || lenFallback;
    const over = t > audioEnd - 100;
    const allJudged = g.counts.done >= g.total;
    if (over && allJudged) finish();
  }

  function finish() {
    const g = game;
    g.state = "done";
    g.finished = true;
    bgm.pause();
    const acc = g.total ? (300 * g.counts.perfect + 100 * g.counts.good + 50 * g.counts.meh) / (300 * g.total) * 100 : 100;
    let rank;
    if (acc === 100) rank = "SS";
    else if (acc >= 95) rank = "S";
    else if (acc >= 90) rank = "A";
    else if (acc >= 80) rank = "B";
    else if (acc >= 70) rank = "C";
    else rank = "D";
    const fc = g.counts.miss === 0 && g.maxCombo === g.total;
    const res = { rank, score: g.score, acc, fc, counts: { ...g.counts } };
    const prev = best[g.map.id];
    if (!prev || prev.acc < acc) { best[g.map.id] = { rank, acc }; saveBest(); }
    $("res-rank").textContent = rank;
    $("res-title").textContent = `${g.map.title} — ${g.map.artist}`;
    $("res-score").textContent = g.score;
    $("res-acc").textContent = acc.toFixed(2) + "%";
    $("res-fc").textContent = fc ? "FULL COMBO" : (g.maxCombo ? `Лучшее комбо: ${g.maxCombo}` : "—");
    $("res-300").textContent = g.counts.perfect;
    $("res-100").textContent = g.counts.good;
    $("res-50").textContent = g.counts.meh;
    $("res-0").textContent = g.counts.miss;
    $("res-best").textContent = prev ? `${prev.acc.toFixed(2)}% · ${prev.rank}` : "—";
    show("results");
    $("btn-pause").style.display = "none";
    buildMenu();
  }

  function spawnPopup(kind, note) {
    const g = game;
    const lane = g.lanes[note.lane];
    const texts = { perfect: "300", good: "100", meh: "50", miss: "MISS" };
    const cols = { perfect: "#22d3ee", good: "#4ade80", meh: "#facc15", miss: "#f87171" };
    g.popup.push({
      text: texts[kind], col: cols[kind], x: lane.cx, y: g.hitLine - 60, born: performance.now(), life: 620,
    });
    if (kind !== "miss") {
      for (let i = 0; i < 8; i++) {
        const a = Math.random() * Math.PI * 2;
        g.particles.push({
          x: lane.cx + Math.cos(a) * 6, y: g.hitLine + Math.sin(a) * 4,
          vy: -140 - Math.random() * 220, vx: (Math.random() - 0.5) * 120,
          r: 2 + Math.random() * 4, col: cols[kind], born: performance.now(), life: 380 + Math.random() * 200,
        });
      }
    }
  }

  /* ---------------- ввод ---------------- */
  function laneFromX(x) {
    const g = game;
    if (!g) return -1;
    for (const l of g.lanes) if (x >= l.x && x <= l.x + l.w) return l.i;
    return -1;
  }

  const getX = (e) => (e.touches && e.touches[0] ? e.touches[0].clientX : e.clientX);
  const getY = (e) => (e.touches && e.touches[0] ? e.touches[0].clientY : e.clientY);

  canvas.addEventListener("touchstart", (e) => {
    e.preventDefault();
    for (const t of e.changedTouches) {
      const lane = laneFromX(t.clientX);
      if (lane >= 0) tapLane(lane, t.identifier);
    }
  }, { passive: false });
  canvas.addEventListener("touchmove", (e) => {
    e.preventDefault();
    for (const t of e.changedTouches) touchMoved(t.identifier, t.clientX);
  }, { passive: false });
  canvas.addEventListener("touchend", (e) => {
    e.preventDefault();
    for (const t of e.changedTouches) touchEnded(t.identifier);
  }, { passive: false });
  canvas.addEventListener("touchcancel", (e) => {
    e.preventDefault();
    for (const t of e.changedTouches) touchEnded(t.identifier);
  }, { passive: false });

  // десктоп/превью
  canvas.addEventListener("pointerdown", (e) => {
    if (e.pointerType === "mouse") tapLane(laneFromX(e.clientX), "mouse");
  });
  window.addEventListener("keydown", (e) => {
    const keys = ["1", "2", "3", "4", "d", "f", "j", "k", "arrowleft", "arrowdown", "arrowup", "arrowright"];
    const idx = keys.indexOf(e.key.toLowerCase());
    if (idx >= 0 && game && game.state === "play") {
      const lane = idx % 4;
      tapLane(lane, `key${lane}`);
      const n = game.holdTouches[`key${lane}`];
      if (n) n.holdKey = true;
    }
  });
  window.addEventListener("keyup", (e) => {
    const keys = ["1", "2", "3", "4", "d", "f", "j", "k", "arrowleft", "arrowdown", "arrowup", "arrowright"];
    const idx = keys.indexOf(e.key.toLowerCase());
    if (idx >= 0) touchEnded(`key${idx % 4}`);
  });

  /* ---------------- кнопки ---------------- */
  $("btn-how").addEventListener("click", () => show("tutorial"));
  $("btn-tut-back").addEventListener("click", () => {
    settings.seenTutorial = true; saveSettings(); show("menu");
  });
  $("btn-cfg").addEventListener("click", () => {
    $("cfg-offset").value = settings.offset;
    $("cfg-approach").value = settings.approach;
    show("settings");
  });
  $("btn-cfg-back").addEventListener("click", () => {
    settings.offset = parseInt($("cfg-offset").value) || 0;
    settings.approach = parseInt($("cfg-approach").value) || 750;
    saveSettings(); show("menu");
  });
  $("btn-pause").addEventListener("click", () => {
    if (game) {
      bgm.pause();
      game.finished = true;
      game._finishedShown = true;
      game.state = "done";
      buildMenu();
      show("menu");
      $("btn-pause").style.display = "none";
    }
  });
  $("btn-retry").addEventListener("click", () => startSong(game ? game.index : 0));
  $("btn-res-menu").addEventListener("click", () => { buildMenu(); show("menu"); });

  /* ---------------- цикл ---------------- */
  function loop() {
    requestAnimationFrame(loop);
    if (game && game.state !== "done") draw();
    else if (game && game.state === "done") {
      // лёгкая задержка перед экраном результатов
      if (!game._endTimer) { game._endTimer = setTimeout(finishGuarded, 900); }
    }
  }
  function finishGuarded() {
    if (game && game.state === "done" && !game._finishedShown) {
      game._finishedShown = true;
      finish();
    }
  }

  // путь к draw без запуска finished-экрана при состоянии > play
  window.addEventListener("resize", () => { if (game) layout(); });

  // dev: ?autotest=1 — авто-прохождение для проверки судейства
  if (/[?&]autotest=1/.test(location.search)) {
    setInterval(() => {
      if (!game || game.state !== "play") return;
      const t = gameClock();
      for (const n of game.notes) {
        if (n.state === "pending" && t >= n.time - 5 && t <= n.time + 80) {
          tapLane(n.lane, "auto" + n.lane);
        }
      }
    }, 4);
  }

  // показать туториал при первом запуске
  buildMenu();
  if (!settings.seenTutorial) show("tutorial");
  else show("menu");
  loop();
})();