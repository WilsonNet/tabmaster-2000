(function () {
  "use strict";

  const DUR_SEC = 212;
  const A_SEC = 4;
  const B_SEC = 24;

  const state = {
    posSec: 12.0,
    speed: 0.75,
    savedSpeed: 0.75,
    restSec: 5,
    loopOn: true,
    cycleAll: false,
    bookmarksOpen: true,
    toast: "Looping 'Intro Arpeggio' (0.75x, rest 5s)"
  };

  function fmtTime(sec) {
    const s = Math.max(0, Math.round(sec));
    const m = Math.floor(s / 60);
    const rem = s % 60;
    return String(m).padStart(2, "0") + ":" + String(rem).padStart(2, "0");
  }

  function renderConsole() {
    const posEl = document.getElementById("tel-pos");
    const spdEl = document.getElementById("tel-speed");
    const savedEl = document.getElementById("tel-saved");
    const restEl = document.getElementById("tel-rest");
    const loopEl = document.getElementById("tel-loop");
    const headEl = document.getElementById("ruler-playhead");
    const toastEl = document.getElementById("console-toast");
    if (!posEl) return;

    posEl.textContent = fmtTime(state.posSec) + " / " + fmtTime(DUR_SEC);
    spdEl.textContent = state.speed.toFixed(2) + "x";
    savedEl.textContent = state.savedSpeed.toFixed(2) + "x";
    restEl.textContent = state.restSec + "s";
    if (loopEl) {
      loopEl.textContent = state.loopOn
        ? (state.cycleAll ? "Cycle [T]" : "Single [T]")
        : "Loop OFF";
    }
    if (headEl) {
      const pct = Math.max(2, Math.min(98, (state.posSec / 70) * 100));
      headEl.style.left = pct.toFixed(1) + "%";
    }
    if (toastEl) {
      toastEl.textContent = state.toast;
    }
  }

  function applyAction(action) {
    switch (action) {
      case "seek-back-5":
        state.posSec = Math.max(0, state.posSec - 5);
        state.toast = "Seek -5s -> " + fmtTime(state.posSec);
        break;
      case "seek-fwd-5":
        state.posSec = Math.min(DUR_SEC, state.posSec + 5);
        state.toast = "Seek +5s -> " + fmtTime(state.posSec);
        break;
      case "seek-back-1":
        state.posSec = Math.max(0, state.posSec - 1);
        state.toast = "Fine seek -1s -> " + fmtTime(state.posSec);
        break;
      case "seek-fwd-1":
        state.posSec = Math.min(DUR_SEC, state.posSec + 1);
        state.toast = "Fine seek +1s -> " + fmtTime(state.posSec);
        break;
      case "frame-step":
        state.posSec = Math.min(DUR_SEC, +(state.posSec + 0.04).toFixed(2));
        state.toast = "Frame +1 (paused for tab inspection)";
        break;
      case "speed-down":
        state.speed = Math.max(0.25, +(state.speed - 0.1).toFixed(2));
        state.toast = "Speed " + state.speed.toFixed(2) + "x (pitch-locked)";
        break;
      case "speed-up":
        state.speed = Math.min(2.0, +(state.speed + 0.1).toFixed(2));
        state.toast = "Speed " + state.speed.toFixed(2) + "x (pitch-locked)";
        break;
      case "save-speed":
        state.savedSpeed = state.speed;
        state.toast = "Saved speed " + state.savedSpeed.toFixed(2) + "x to 'Intro Arpeggio'";
        break;
      case "rest-up":
        state.restSec = Math.min(30, state.restSec + 1);
        state.toast = "Breath rest interval -> " + state.restSec + "s";
        break;
      case "rest-down":
        state.restSec = Math.max(0, state.restSec - 1);
        state.toast = "Breath rest interval -> " + state.restSec + "s";
        break;
      case "toggle-loop":
        state.cycleAll = !state.cycleAll;
        state.toast = state.cycleAll ? "Loop mode: Cycle All bookmarks" : "Loop mode: Single section";
        break;
      case "jump-loop":
        state.posSec = A_SEC;
        state.loopOn = true;
        state.toast = "Wrapped A (" + fmtTime(A_SEC) + ") -> Breathe " + state.restSec + "s";
        break;
      default:
        break;
    }
    renderConsole();
  }

  function flashButton(btn) {
    if (!btn) return;
    btn.classList.add("is-pressed");
    window.setTimeout(function () {
      btn.classList.remove("is-pressed");
    }, 150);
  }

  function initKeycapConsole() {
    const buttons = document.querySelectorAll("[data-key-action]");
    if (!buttons.length) return;

    buttons.forEach(function (btn) {
      btn.addEventListener("click", function () {
        applyAction(btn.getAttribute("data-key-action"));
        flashButton(btn);
      });
    });

    const keyMap = {
      h: "seek-back-5",
      l: "seek-fwd-5",
      H: "seek-back-1",
      L: "seek-fwd-1",
      ".": "frame-step",
      "[": "speed-down",
      "]": "speed-up",
      s: "save-speed",
      r: "rest-down",
      R: "rest-up",
      T: "toggle-loop"
    };

    document.addEventListener("keydown", function (ev) {
      if (ev.metaKey || ev.ctrlKey || ev.altKey) return;
      const tag = ev.target && ev.target.tagName ? ev.target.tagName.toLowerCase() : "";
      if (tag === "input" || tag === "textarea") return;
      const mapped = keyMap[ev.key];
      if (!mapped) return;
      applyAction(mapped);
      const match = document.querySelector('[data-key-action="' + mapped + '"]');
      flashButton(match);
    });

    renderConsole();
  }

  function initCaptureSwitcher() {
    const tabs = document.querySelectorAll("[data-capture-tab]");
    const img = document.getElementById("capture-image");
    const title = document.getElementById("capture-title");
    const desc = document.getElementById("capture-desc");
    const points = document.getElementById("capture-points");
    if (!tabs.length || !img) return;

    tabs.forEach(function (tab) {
      tab.addEventListener("click", function () {
        tabs.forEach(function (t) {
          t.classList.remove("is-active");
          t.setAttribute("aria-selected", "false");
        });
        tab.classList.add("is-active");
        tab.setAttribute("aria-selected", "true");

        img.src = tab.getAttribute("data-src");
        img.alt = tab.getAttribute("data-title");
        title.textContent = tab.getAttribute("data-title");
        desc.textContent = tab.getAttribute("data-desc");

        const rawPoints = (tab.getAttribute("data-points") || "").split("||");
        points.innerHTML = "";
        rawPoints.forEach(function (item) {
          const parts = item.split("::");
          if (parts.length !== 2) return;
          const li = document.createElement("li");
          const kbd = document.createElement("kbd");
          kbd.textContent = parts[0];
          const span = document.createElement("span");
          span.textContent = parts[1];
          li.appendChild(kbd);
          li.appendChild(span);
          points.appendChild(li);
        });
      });
    });
  }

  function initCopyButtons() {
    document.querySelectorAll("[data-copy-target]").forEach(function (btn) {
      btn.addEventListener("click", function () {
        const targetId = btn.getAttribute("data-copy-target");
        const srcEl = document.getElementById(targetId);
        if (!srcEl) return;
        const text = srcEl.innerText.replace(/^\$\s*/, "");
        if (navigator.clipboard && navigator.clipboard.writeText) {
          navigator.clipboard.writeText(text).catch(function () {});
        }
        const labelEl = btn.querySelector(".copy-label");
        const prev = labelEl ? labelEl.textContent : "";
        btn.classList.add("is-copied");
        if (labelEl) labelEl.textContent = "Copied";
        window.setTimeout(function () {
          btn.classList.remove("is-copied");
          if (labelEl) labelEl.textContent = prev || "Copy";
        }, 1600);
      });
    });
  }

  initKeycapConsole();
  initCaptureSwitcher();
  initCopyButtons();
})();
