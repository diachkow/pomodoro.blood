// The page is the timer. Until you press start, scrolling spends the time. After that, the clock does.
const $ = (q) => document.querySelector(q);
const PRESETS = [[25, 5], [50, 10], [40, 20]];
let chosen = 0;
/** What runs, or null while the page is scrolled by hand: phase, how many seconds it lasts, and when it ends or what is left while paused. */
let run = null;

// ---- The moon

const moon = $("#moon");
let face = null;
function measure() {
  const { clientWidth: w, clientHeight: h } = moon.parentElement, isSmall = w < 560, cell = isSmall ? 2 : 3;
  const radius = (isSmall ? Math.min(w * .42, h * .42) : Math.min(w * .56, h * .44)) / cell;
  const wide = Math.ceil(w / cell), high = Math.ceil(h / cell), cx = wide * (isSmall ? .66 : .6), cy = high * (isSmall ? .3 : .35);
  moon.style.width = `${wide * cell}px`; moon.style.height = `${high * cell}px`;
  const light = new Float32Array(wide * high).fill(-1), across = new Float32Array(wide * high);
  for (let row = 0; row < high; row++) for (let column = 0; column < wide; column++) {
    const x = (column + .5 - cx) / radius, y = (row + .5 - cy) / radius, v = brightness(x, y);
    if (v === null) continue;
    light[row * wide + column] = v;
    across[row * wide + column] = x / Math.sqrt(1 - y * y);
  }
  face = { wide, high, light, across, drawn: null };
}

/** The left part is what is left of now, the right one what comes next, and a dark line is between them. */
const edgeAt = (left) => left > .995 ? 2 : left < .005 ? -2 : 2 * left - 1;
function wane(left, phase) {
  const edge = Math.round(edgeAt(left) * 300) / 300, key = `${edge} ${phase} ${isDark.matches}`;
  if (face.drawn === key) return;
  face.drawn = key;
  const [now, next] = phase === "focus" ? ["red", "bone"] : ["bone", "red"];
  engrave(moon, face.wide, face.high, (column, row) => {
    const i = row * face.wide + column, v = face.light[i], x = face.across[i];
    if (v < 0) return null;
    if (x >= edge && x < edge + .035) return null;
    const kind = x < edge ? now : next;
    return [kind === "red" ? Math.min(.9, v) : Math.min(1, isDark.matches ? v / .72 : v), kind];
  });
}

// ---- The time

const lengthOf = (phase) => 60 * PRESETS[chosen][phase === "focus" ? 0 : 1];
const secondsLeft = () => run.until === null ? run.left : Math.max(0, (run.until - Date.now()) / 1000);
const begin = (phase) => { const length = lengthOf(phase); run = { phase, length, left: length, until: Date.now() + length * 1000 }; };

/** Scrolling to the installation is one focus. There, the break begins. */
function now() {
  if (run) return { phase: run.phase, left: secondsLeft(), length: run.length };
  const end = $("#install").offsetTop - innerHeight * .45, spent = Math.min(1, Math.max(0, scrollY / Math.max(1, end)));
  const phase = spent < 1 ? "focus" : "rest", length = lengthOf(phase);
  return { phase, length, left: phase === "focus" ? length * (1 - spent) : length };
}

let shown = "", iconAt = "";
function show() {
  const { phase, left, length } = now(), seconds = Math.ceil(left), part = left / length;
  const words = [Math.floor(seconds / 60), seconds % 60].map((n) => String(n).padStart(2, "0")).join(":");
  wane(part, phase);
  const at = `${Math.round(part * 200)} ${phase} ${isDark.matches}`;
  if (at !== iconAt) { iconAt = at; $("#icon").innerHTML = iconOf(part, phase); }
  const state = `${words} ${phase} ${run ? run.until : ""} ${chosen}`;
  if (state === shown) return;
  shown = state;
  const digits = [...words].map((c) => `<b${c === ":" ? ' class="k"' : ""}>${c}</b>`).join("");
  for (const layer of $("#time").children) layer.innerHTML = digits;
  $("#time").setAttribute("aria-label", `${Math.floor(seconds / 60)} minutes ${seconds % 60} seconds`);
  $("#bar-time").textContent = words;
  const ends = run?.until && new Date(run.until).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
  $("#says").textContent = ends ? `${phase} until ${ends}` : run ? "paused" : phase === "rest" ? "time for a break" : `then ${PRESETS[chosen][1]} min of rest`;
  $("#go").textContent = !run ? "start" : run.until !== null ? "pause" : run.left === run.length ? "start" : "resume";
  $(".presets").hidden = !!run; $("#skip").hidden = $("#stop").hidden = !run;
  document.title = run ? `${words} ${phase}` : title;
}
const title = document.title;

function tick() {
  if (run?.until && secondsLeft() <= 0) {
    // As in the app: the break starts by itself, and the next focus waits.
    begin(run.phase === "focus" ? "rest" : "focus");
    if (run.phase === "focus") run.until = null;
  }
  show();
}

$("#go").onclick = () => {
  if (!run) begin("focus");
  else if (run.until !== null) Object.assign(run, { left: secondsLeft(), until: null });
  else run.until = Date.now() + run.left * 1000;
  show();
};
$("#skip").onclick = () => { begin(run.phase === "focus" ? "rest" : "focus"); show(); };
$("#stop").onclick = () => { run = null; show(); $("#go").focus({ preventScroll: true }); };

const presets = PRESETS.map((preset, i) => {
  const button = document.createElement("button"), canvas = document.createElement("canvas");
  button.append(canvas, preset.join("/"));
  button.setAttribute("aria-label", `${preset[0]} minutes of focus, ${preset[1]} of rest`);
  button.onclick = () => { chosen = i; paint(); };
  $(".presets").append(button);
  return { button, canvas, preset };
});

function paint() {
  presets.forEach(({ button, canvas, preset }, i) => { button.setAttribute("aria-pressed", i === chosen); drawPreset(canvas, preset, i === chosen); });
  $(".phases").innerHTML = [1, .75, .5, .25, 0].map((left, i) => `<div data-reveal class="in">${iconOf(left)}${["25:00", "18:45", "12:30", "06:15", "00:00"][i]}</div>`).join("");
  show();
}

let isDue = false;
const soon = () => { if (!isDue) { isDue = true; requestAnimationFrame(() => { isDue = false; show(); }); } };
addEventListener("scroll", soon, { passive: true });
new ResizeObserver(() => { measure(); show(); }).observe(moon.parentElement);
isDark.addEventListener("change", () => { shown = iconAt = ""; paint(); });
setInterval(tick, 250);
measure();
paint();

// ---- The rest of the page

const seen = new IntersectionObserver((entries) => {
  let wait = 0;
  for (const { isIntersecting, target } of entries) if (isIntersecting) {
    target.style.setProperty("--wait", `${70 * wait++}ms`);
    target.classList.add("in");
    seen.unobserve(target);
  }
}, { rootMargin: "0px 0px -8% 0px" });
document.querySelectorAll("[data-reveal]:not(.in)").forEach((part) => seen.observe(part));
