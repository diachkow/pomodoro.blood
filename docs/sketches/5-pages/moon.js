// What the five pages share: the moon as in pkg/panel/engraving.blood, the icon as in pkg/mac/mac.m, and the numbers to switch pages.
const isDark = matchMedia("(prefers-color-scheme: dark)");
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

function inkOf(v, kind, limit, dark) {
  const inks = dark ? INKS.dark : INKS.light;
  if (kind === "red") return v > .8 && (v - .8) / .2 > limit ? inks.glint : v / (dark ? .72 : .45) > limit ? inks.red : inks.dark;
  if (kind === "bone") return v > limit === dark ? inks.bone : null;
  return v > limit ? inks.gone : null;
}

/** `shade(column, row)` gives a brightness, what the cell is part of and whether it is on dark ground, or nothing. */
function engrave(canvas, wide, high, shade) {
  Object.assign(canvas, { width: wide, height: high });
  const context = canvas.getContext("2d"), image = context.createImageData(wide, high);
  for (let y = 0; y < high; y++) for (let x = 0; x < wide; x++) {
    const found = shade(x, y), ink = found && inkOf(found[0], found[1], LIMIT[(y & 7) << 3 | (x & 7)], found[2] ?? isDark.matches);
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

/** A moon on a canvas of `w` × `h` points. `kindAt(x)` says what is at a place from -1 (left) to 1: a kind, and maybe the ground. */
function drawMoon(canvas, { w, h, cell, cx, cy, r }, kindAt) {
  const wide = Math.ceil(w / cell), high = Math.ceil(h / cell);
  Object.assign(canvas.style, { width: `${wide * cell}px`, height: `${high * cell}px` });
  engrave(canvas, wide, high, (column, row) => {
    const x = ((column + .5) * cell - cx) / r, y = ((row + .5) * cell - cy) / r, v = brightness(x, y);
    if (v === null) return null;
    const [kind, dark = isDark.matches] = kindAt(x, y) ?? [];
    return kind && [kind === "red" ? Math.min(.9, v) : Math.min(1, kind === "bone" && dark ? v / .72 : v), kind, dark];
  });
}

/** A small moon for a preset. An hour is a full one: first the focus, then the break. */
function drawPreset(canvas, [focus, rest], isChosen, cells = 24) {
  const hour = Math.max(60, focus + rest);
  engrave(canvas, cells, cells, (column, row) => {
    const x = (column + .5 - cells / 2) / (cells / 2 - .5), y = (row + .5 - cells / 2) / (cells / 2 - .5), q = x * x + y * y;
    if (q > 1) return null;
    const at = x / Math.sqrt(1 - y * y);
    if (at < 2 * focus / hour - 1) return [.62, isChosen ? "red" : "bone"];
    if (at < 2 * (focus + rest) / hour - 1) return [.9, isChosen ? "bone" : "gone"];
    return q > .86 ? [.8, "gone"] : null;
  });
}

let icons = 0;
/** The icon in the menu bar, with `left` of the time left. */
function iconOf(left, phase = "focus") {
  const r = 8.9, gap = 1.7, id = `icon${icons++}`, [now, next] = phase === "focus" ? ["red", "bone"] : ["bone", "red"];
  const wide = left > .985 ? r : left < .015 ? -r - gap : Math.max(-r + 1, Math.min(r - gap - 1, (2 * left - 1) * r));
  const part = (w, side) => `M10 ${10 - r}A${r} ${r} 0 0 ${side} 10 ${10 + r}A${Math.abs(w)} ${r} 0 0 ${w > 0 ? 0 : 1} 10 ${10 - r}Z`;
  const craters = [[6.6, 6.8, 2.3], [13.2, 12.9, 2.7], [13.6, 6.4, 1.4], [6.9, 13.4, 1.5], [10.3, 9.6, 1]].map(([x, y, c]) => `<circle class="rim" cx="${x + .45}" cy="${y + .45}" r="${c}"/><circle class="hole" cx="${x}" cy="${y}" r="${c}"/>`).join("");
  const surface = (path, kind, name) => `<clipPath id="${name}"><path d="${path}"/></clipPath><g class="on-${kind}" clip-path="url(#${name})"><path class="face" d="M0 0h20v20H0z"/>${craters}</g>`;
  const whole = `M${10 - r} 10a${r} ${r} 0 1 0 ${2 * r} 0a${r} ${r} 0 1 0 ${-2 * r} 0Z`;
  const inside = wide >= r ? surface(whole, now, id) : wide <= -r ? surface(whole, next, id) : surface(part(wide, 0), now, `${id}a`) + surface(part(wide + gap, 1), next, `${id}b`);
  return `<svg viewBox="1 1 18 18" aria-hidden="true">${inside}</svg>`;
}
document.querySelectorAll("[data-icon]").forEach((place) => { place.innerHTML = iconOf(+place.dataset.icon, place.dataset.phase); });

/** Draws now, and again when the window or the system's look changes. */
function draw(paint) {
  paint();
  addEventListener("resize", paint);
  isDark.addEventListener("change", paint);
}

document.querySelectorAll(".command button").forEach((button) => {
  button.onclick = async () => {
    await navigator.clipboard.writeText(button.previousElementSibling.textContent);
    button.textContent = "copied";
    setTimeout(() => { button.textContent = "copy"; }, 1600);
  };
});

// Only for choosing: 1 to 5, as keys or at the bottom of the window.
const pages = document.createElement("nav");
pages.className = "choose";
pages.setAttribute("aria-label", "The five sketches");
const here = +location.pathname.match(/(\d)\.html/)?.[1];
pages.innerHTML = [1, 2, 3, 4, 5].map((n) => `<a href="${n}.html"${n === here ? ' aria-current="page"' : ""}>${n}</a>`).join("");
document.body.append(pages);
addEventListener("keydown", (event) => { if (/^[1-5]$/.test(event.key) && !event.metaKey && !event.ctrlKey && !event.altKey) location.href = `${event.key}.html`; });
