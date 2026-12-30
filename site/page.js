// The page is the timer. Until you press start, scrolling spends the time. After that, the clock does.
const $ = (q) => document.querySelector(q);
const isDark = matchMedia("(prefers-color-scheme: dark)");
const PRESETS = [[25, 5], [50, 10], [40, 20]];
let chosen = 0;
/** What runs, or null while the page is scrolled by hand: phase, how many seconds it lasts, and when it ends or what is left while paused. */
let run = null;

// ---- The moon, as in pkg/panel/engraving.blood

const INKS = {
  dark: { red: [220, 31, 58], glint: [255, 226, 218], bone: [227, 225, 221], gone: [84, 80, 75], dark: null },
  light: { red: [220, 31, 58], glint: [255, 236, 230], bone: [20, 18, 15], gone: [176, 171, 160], dark: [20, 18, 15] },
};
const CRATERS = [[-.45, -.34, .16], [.1, -.55, .09], [.42, -.18, .12], [-.12, -.05, .065], [-.58, .2, .085], [.02, .4, .15], [.5, .36, .08], [-.3, .6, .07], [.66, .06, .05], [.24, .1, .045], [-.76, -.06, .05], [.3, -.72, .05], [-.18, -.72, .06], [.36, .7, .06], [-.28, .2, .04], [-.14, -.4, .035], [.18, -.26, .05], [-.4, .02, .035], [.28, .52, .035], [-.02, .74, .05], [.7, -.3, .06], [-.62, .46, .05], [.5, -.5, .04], [-.02, .14, .03]];
/** 0 to 1, spread as evenly as possible over 8 × 8 cells. */
const LIMIT = Array.from({ length: 64 }, (_, i) => {
  const y = i >> 3, a = (i & 7) ^ y;
  let n = 0;
  for (let bit = 0; bit < 3; bit++) n = (n << 2) | (((a >> bit) & 1) << 1) | ((y >> bit) & 1);
  return (n + .5) / 64;
});

function inkOf(v, kind, limit) {
  const inks = isDark.matches ? INKS.dark : INKS.light;
  if (kind === "red") return v > .8 && (v - .8) / .2 > limit ? inks.glint : v / (isDark.matches ? .72 : .45) > limit ? inks.red : inks.dark;
  if (kind === "bone") return v > limit === isDark.matches ? inks.bone : null;
  return v > limit ? inks.gone : null;
}

/** `shade(column, row)` gives a brightness and what the cell is part of, or nothing. */
function engrave(canvas, wide, high, shade) {
  if (canvas.width !== wide || canvas.height !== high) Object.assign(canvas, { width: wide, height: high });
  const context = canvas.getContext("2d"), image = context.createImageData(wide, high);
  for (let y = 0; y < high; y++) for (let x = 0; x < wide; x++) {
    const found = shade(x, y), ink = found && inkOf(found[0], found[1], LIMIT[(y & 7) << 3 | (x & 7)]);
    if (ink) image.data.set([...ink, 255], (y * wide + x) * 4);
  }
  context.putImageData(image, 0, 0);
}

function brightness(x, y) {
  const q = x * x + y * y;
  if (q > 1) return null;
  const l = Math.sqrt(1 - q);
  let v = .4 + .36 * l ** .7 - .2 * Math.max(0, Math.sin(x * 3.1 + 1) * Math.cos(y * 3.7 - x * 1.9));
  for (const [cx, cy, r] of CRATERS) {
    const dx = x - cx, dy = y - cy, d = Math.hypot(dx, dy) / r;
    if (d >= 1.25) continue;
    const s = (dx * -.45 + dy * -.5) / (r * d + .001);
    v += d < 1 ? -.16 - .6 * s * d * d : 2 * Math.max(0, s) * (1.25 - d);
  }
  return Math.max(q > .975 ? .16 : 0, l < .1 ? v * l / .1 : v);
}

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
function drawMoon(left, phase) {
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

/** A small moon for a preset. An hour is a full one: first the focus, then the break. */
function drawPreset(canvas, [focus, rest], isChosen) {
  const cells = 24, hour = Math.max(60, focus + rest);
  engrave(canvas, cells, cells, (column, row) => {
    const x = (column + .5 - cells / 2) / (cells / 2 - .5), y = (row + .5 - cells / 2) / (cells / 2 - .5), q = x * x + y * y;
    if (q > 1) return null;
    const at = x / Math.sqrt(1 - y * y);
    if (at < 2 * focus / hour - 1) return [.62, isChosen ? "red" : "bone"];
    if (at < 2 * (focus + rest) / hour - 1) return [.9, isChosen ? "bone" : "gone"];
    return q > .86 ? [.8, "gone"] : null;
  });
}

// ---- The icon, as in pkg/mac/mac.m

/** On a square of 20. `id` keeps the clips of several icons apart. */
function iconOf(left, phase, id) {
  const dark = isDark.matches;
  const red = dark ? ["#ee3049", "#8a1226", "#ffb9ae"] : ["#cf1a35", "#76091c", "#f79a90"], bone = dark ? ["#eeece7", "#97928a", "#fff"] : ["#24211d", "#6d675f", "#000"];
  const [now, next] = phase === "focus" ? [red, bone] : [bone, red], r = 8.9, gap = 1.7;
  const wide = left > .985 ? r : left < .015 ? -r - gap : Math.max(-r + 1, Math.min(r - gap - 1, (2 * left - 1) * r));
  const part = (w, side) => `M10 ${10 - r}A${r} ${r} 0 0 ${side} 10 ${10 + r}A${Math.abs(w)} ${r} 0 0 ${w > 0 ? 0 : 1} 10 ${10 - r}Z`;
  const surface = (path, [ground, shadow, light], name) => `<clipPath id="${name}"><path d="${path}"/></clipPath><g clip-path="url(#${name})"><path fill="${ground}" d="M0 0h20v20H0z"/>${[[6.6, 6.8, 2.3], [13.2, 12.9, 2.7], [13.6, 6.4, 1.4], [6.9, 13.4, 1.5], [10.3, 9.6, 1]].map(([x, y, c]) => `<circle cx="${x + .45}" cy="${y + .45}" r="${c}" fill="${light}"/><circle cx="${x}" cy="${y}" r="${c}" fill="${shadow}"/>`).join("")}</g>`;
  const whole = `M${10 - r} 10a${r} ${r} 0 1 0 ${2 * r} 0a${r} ${r} 0 1 0 ${-2 * r} 0Z`;
  if (wide >= r) return surface(whole, now, `${id}a`);
  if (wide <= -r) return surface(whole, next, `${id}b`);
  return surface(part(wide, 0), now, `${id}a`) + surface(part(wide + gap, 1), next, `${id}b`);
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
  drawMoon(part, phase);
  const at = `${Math.round(part * 200)} ${phase} ${isDark.matches}`;
  if (at !== iconAt) { iconAt = at; $("#icon").innerHTML = iconOf(part, phase, "bar"); }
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
  $(".phases").innerHTML = [1, .75, .5, .25, 0].map((left, i) => `<div data-reveal class="in"><svg viewBox="1 1 18 18" aria-hidden="true">${iconOf(left, "focus", `p${i}`)}</svg>${["25:00", "18:45", "12:30", "06:15", "00:00"][i]}</div>`).join("");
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

$("#copy").onclick = async () => {
  await navigator.clipboard.writeText($("#command").textContent);
  $("#copy").textContent = "copied";
  setTimeout(() => { $("#copy").textContent = "copy"; }, 1600);
};

const seen = new IntersectionObserver((entries) => {
  let wait = 0;
  for (const { isIntersecting, target } of entries) if (isIntersecting) {
    target.style.setProperty("--wait", `${70 * wait++}ms`);
    target.classList.add("in");
    seen.unobserve(target);
  }
}, { rootMargin: "0px 0px -8% 0px" });
document.querySelectorAll("[data-reveal]:not(.in)").forEach((part) => seen.observe(part));
