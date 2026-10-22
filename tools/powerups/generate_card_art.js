// Draws the powerup card illustrations: one original toon scene per powerup (ink outlines, the
// game's palette, a backdrop per card type), rendered by headless Edge/Chrome into
// assets/powerups/art/<id>.webp. Card frames are drawn by the game (ui/widgets/PowerupCard.gd);
// these are only the art windows.
//
//   NODE_PATH=<dir with puppeteer-core> node tools/powerups/generate_card_art.js [--only id,id] [--sheet out.png]
//
// Set BROWSER to a Chrome binary if Edge isn't at its default path.

const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '..', '..');
const OUT = path.join(ROOT, 'assets', 'powerups', 'art');
const BROWSER = process.env.BROWSER || 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe';
const W = 480;
const H = 360;
const PX = 2; // render scale: 960x720 source, then downscaled to OUT_W
const OUT_W = 448;
const OUT_H = 336;

const INK = '#1d1736';
const PAPER = '#fff8ec';
const C = {
  pink: '#ff4f8b', blue: '#3d8bff', yellow: '#ffcf3f', mint: '#27c98f', purple: '#8b5cf6', red: '#ff5a5f',
  gold: '#ffb703', orange: '#ff8a3d', sky: '#7cc4ff', ice: '#bfeaff', sand: '#e7c27a', wood: '#9a6a43',
  grey: '#b9c2d6', dark: '#3a3358', white: '#ffffff', green: '#4caf50', brown: '#7a5233', steel: '#8e9bb5',
};
const SW = 7; // ink stroke width

// Card type backdrops: [top, bottom, accent].
const KIND = {
  clock: ['#7ff0cc', '#15a77a', '#d6fff1'],
  intel: ['#3156a8', '#101a45', '#7fb6ff'],
  tactics: ['#b99bff', '#5a2fc2', '#e7dcff'],
  trap: ['#ff8fae', '#c41d4c', '#ffe1ea'],
  support: ['#ffe27a', '#e58b12', '#fff4cf'],
};

// --- SVG primitives -----------------------------------------------------------------------------

// Ink outline attributes; `extra` may override the stroke colour or width.
const has = (extra, attr) => new RegExp('(^|\\s)' + attr + '=').test(extra);
const ink = (extra = '') => `${has(extra, 'stroke') ? '' : `stroke="${INK}" `}${has(extra, 'stroke-width') ? '' : `stroke-width="${SW}" `}stroke-linejoin="round" stroke-linecap="round"${extra}`;
const g = (t, ...kids) => `<g transform="${t}">${kids.join('')}</g>`;
const P = (d, fill, extra = '') => `<path d="${d}" fill="${fill}" ${ink(extra)}/>`;
const line = (d, w = SW, color = INK) => `<path d="${d}" fill="none" stroke="${color}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
const circle = (cx, cy, r, fill, extra = '') => `<circle cx="${cx}" cy="${cy}" r="${r}" fill="${fill}" ${ink(extra)}/>`;
const ellipse = (cx, cy, rx, ry, fill, extra = '') => `<ellipse cx="${cx}" cy="${cy}" rx="${rx}" ry="${ry}" fill="${fill}" ${ink(extra)}/>`;
const rect = (x, y, w, h, r, fill, extra = '') => `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${fill}" ${ink(extra)}/>`;
const poly = (pts, fill, extra = '') => `<polygon points="${pts.map((p) => p.join(',')).join(' ')}" fill="${fill}" ${ink(extra)}/>`;
const shadow = (cx, cy, rx, ry, a = 0.25) => `<ellipse cx="${cx}" cy="${cy}" rx="${rx}" ry="${ry}" fill="${INK}" opacity="${a}"/>`;
const shine = (d, a = 0.45) => `<path d="${d}" fill="#ffffff" opacity="${a}"/>`;
const text = (x, y, s, fill, size, extra = '') => `<text x="${x}" y="${y}" font-family="Lilita One" font-size="${size}" text-anchor="middle" fill="${fill}" stroke="${INK}" ${has(extra, 'stroke-width') ? '' : `stroke-width="${Math.max(4, size / 7)}" `}paint-order="stroke" stroke-linejoin="round"${extra}>${s}</text>`;

function starPts(cx, cy, r1, r2, n = 5, rot = -90) {
  const pts = [];
  for (let i = 0; i < n * 2; i++) {
    const r = i % 2 === 0 ? r1 : r2;
    const a = ((rot + (i * 180) / n) * Math.PI) / 180;
    pts.push([+(cx + Math.cos(a) * r).toFixed(1), +(cy + Math.sin(a) * r).toFixed(1)]);
  }
  return pts;
}
const star = (cx, cy, r, fill = C.yellow, extra = '') => poly(starPts(cx, cy, r, r * 0.45), fill, extra);
const sparkle = (cx, cy, s, fill = C.white) => P(`M${cx} ${cy - s} Q${cx + s * 0.18} ${cy - s * 0.18} ${cx + s} ${cy} Q${cx + s * 0.18} ${cy + s * 0.18} ${cx} ${cy + s} Q${cx - s * 0.18} ${cy + s * 0.18} ${cx - s} ${cy} Q${cx - s * 0.18} ${cy - s * 0.18} ${cx} ${cy - s}Z`, fill, ` stroke-width="4"`);
const sparkles = (list) => list.map(([x, y, s, f]) => sparkle(x, y, s, f)).join('');
function rays(cx, cy, r1, r2, n, color, a = 0.35, width = 10) {
  let out = '';
  for (let i = 0; i < n; i++) {
    const ang = (i * 2 * Math.PI) / n;
    out += `<path d="M${cx + Math.cos(ang) * r1} ${cy + Math.sin(ang) * r1} L${cx + Math.cos(ang) * r2} ${cy + Math.sin(ang) * r2}" stroke="${color}" stroke-width="${width}" stroke-linecap="round" opacity="${a}"/>`;
  }
  return out;
}
const speedLines = (x, y, n, len, gap, color = C.white, a = 0.8) => Array.from({ length: n }, (_, i) =>
  `<path d="M${x} ${y + i * gap} h${-len + (i % 2) * 18}" stroke="${color}" stroke-width="7" stroke-linecap="round" opacity="${a}"/>`).join('');

// --- Backdrops ------------------------------------------------------------------------------------

function backdrop(kind) {
  const [top, bottom, accent] = KIND[kind];
  let deco = '';
  if (kind === 'clock') {
    deco = `<g opacity="0.22">${circle(380, 70, 120, 'none', ' stroke="#ffffff" stroke-width="10"')}`
      + Array.from({ length: 12 }, (_, i) => { const a = (i * Math.PI) / 6; return `<path d="M${380 + Math.cos(a) * 95} ${70 + Math.sin(a) * 95} L${380 + Math.cos(a) * 110} ${70 + Math.sin(a) * 110}" stroke="#fff" stroke-width="9" stroke-linecap="round"/>`; }).join('')
      + '</g>';
  } else if (kind === 'intel') {
    let grid = '';
    for (let x = 0; x <= W; x += 40) grid += `<path d="M${x} 0V${H}" stroke="${accent}" stroke-width="2" opacity="0.18"/>`;
    for (let y = 0; y <= H; y += 40) grid += `<path d="M0 ${y}H${W}" stroke="${accent}" stroke-width="2" opacity="0.18"/>`;
    deco = grid + [[50, 40], [420, 60], [300, 30], [120, 90], [450, 150]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="3" fill="#fff" opacity="0.7"/>`).join('');
  } else if (kind === 'tactics') {
    deco = Array.from({ length: 9 }, (_, i) => `<path d="M${-60 + i * 70} ${H} L${80 + i * 70} 0" stroke="${accent}" stroke-width="26" opacity="0.13"/>`).join('');
  } else if (kind === 'trap') {
    let stripes = '';
    for (let x = -40; x < W + 40; x += 44) stripes += `<path d="M${x} ${H} l26 -34 h22 l-26 34z" fill="${INK}" opacity="0.85"/>`;
    deco = `<rect x="0" y="${H - 34}" width="${W}" height="34" fill="${C.yellow}"/>${stripes}<path d="M0 ${H - 34}H${W}" stroke="${INK}" stroke-width="5"/>`;
  } else if (kind === 'support') {
    deco = rays(W / 2, H * 0.55, 30, 420, 18, '#ffffff', 0.22, 26);
  }
  return `<defs><linearGradient id="bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${top}"/><stop offset="1" stop-color="${bottom}"/></linearGradient>`
    + `<radialGradient id="glow" cx="0.5" cy="0.55" r="0.55"><stop offset="0" stop-color="#ffffff" stop-opacity="0.35"/><stop offset="1" stop-color="#ffffff" stop-opacity="0"/></radialGradient></defs>`
    + `<rect width="${W}" height="${H}" fill="url(#bg)"/><rect width="${W}" height="${H}" fill="url(#glow)"/>${deco}`;
}

// --- Motifs -----------------------------------------------------------------------------------------

// A game piece: standing plaque on a slab with a round badge. face: star | q | chevron | spy | flag | sun | none.
function chip(x, y, s = 1, o = {}) {
  const enemy = !!o.enemy;
  const body = o.body || (enemy ? '#4a4170' : PAPER);
  const base = o.base || (enemy ? C.pink : C.blue);
  const badge = o.badge || (enemy ? '#6d5fb0' : C.blue);
  const face = o.face || 'star';
  let icon = '';
  if (face === 'star') icon = star(0, -64, 15, C.yellow, ' stroke-width="4"');
  else if (face === 'q') icon = text(0, -51, '?', C.white, 38);
  else if (face === 'chevron') icon = line('M-14 -56 L0 -70 L14 -56', 8, C.yellow) + line('M-14 -46 L0 -60 L14 -46', 8, C.yellow);
  else if (face === 'sun') icon = circle(0, -64, 10, C.yellow, ' stroke-width="4"') + rays(0, -64, 13, 20, 8, C.yellow, 1, 4);
  else if (face === 'spy') icon = P('M-20 -58 Q0 -86 20 -58 Z', INK, ' stroke-width="3"') + rect(-24, -61, 48, 7, 3, INK, ' stroke-width="2"') + rect(-14, -50, 28, 9, 4, C.white, ' stroke-width="3"');
  else if (face === 'flag') icon = line('M-8 -80 V-46', 5) + P('M-8 -80 L16 -72 L-8 -63 Z', C.red, ' stroke-width="4"');
  else if (face === 'up') icon = P('M0 -84 L16 -64 H6 V-46 H-6 V-64 H-16 Z', C.yellow, ' stroke-width="4"');
  return g(`translate(${x} ${y}) rotate(${o.rot || 0}) scale(${s})`,
    o.noShadow ? '' : shadow(0, 10, 54, 13),
    rect(-48, -16, 96, 26, 12, base),
    rect(-41, -114, 82, 102, 20, body),
    shine('M-33 -104 h50 q10 0 10 10 v6 q-30 -8 -60 4 z', enemy ? 0.15 : 0.6),
    circle(0, -64, 28, badge, ' stroke-width="5"'),
    icon);
}

function hourglass(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 92, 70, 14),
    rect(-66, -96, 132, 22, 9, C.wood), rect(-66, 70, 132, 22, 9, C.wood),
    P('M-48 -74 C-48 -10 -8 -10 -8 0 C-8 10 -48 10 -48 70 H48 C48 10 8 10 8 0 C8 -10 48 -10 48 -74 Z', '#e9f8ff'),
    P('M-34 -56 C-30 -26 -6 -16 0 -6 C6 -16 30 -26 34 -56 Z', C.sand, ' stroke-width="4"'),
    P('M-36 66 C-30 40 -10 32 0 26 C10 32 30 40 36 66 Z', C.sand, ' stroke-width="4"'),
    `<path d="M0 -4 V30" stroke="${C.sand}" stroke-width="5" stroke-dasharray="4 6"/>`,
    shine('M-40 -66 C-40 -40 -30 -26 -22 -20 C-30 -30 -32 -48 -30 -66Z', 0.7));
}

function clockFace(x, y, r, o = {}) {
  const hands = o.hands !== false;
  let ticks = '';
  for (let i = 0; i < 12; i++) {
    const a = (i * Math.PI) / 6;
    ticks += `<path d="M${Math.cos(a) * r * 0.72} ${Math.sin(a) * r * 0.72} L${Math.cos(a) * r * 0.84} ${Math.sin(a) * r * 0.84}" stroke="${INK}" stroke-width="5" stroke-linecap="round"/>`;
  }
  return g(`translate(${x} ${y})`,
    o.noShadow ? '' : shadow(0, r + 14, r * 0.9, 14),
    circle(0, 0, r, o.rim || C.red), circle(0, 0, r * 0.82, PAPER, ' stroke-width="5"'), ticks,
    hands ? line(`M0 0 L0 ${-r * 0.55}`, 8) + line(`M0 0 L${r * 0.4} ${r * 0.12}`, 8) : '',
    circle(0, 0, 7, INK, ' stroke-width="2"'),
    shine(`M${-r * 0.6} ${-r * 0.5} q${r * 0.3} ${-r * 0.35} ${r * 0.75} ${-r * 0.32} q${-r * 0.5} ${r * 0.05} ${-r * 0.6} ${r * 0.3}z`, 0.5));
}

function stopwatch(x, y, r, rim = C.gold) {
  return g(`translate(${x} ${y})`,
    rect(-12, -r - 26, 24, 18, 6, rim), rect(-20, -r - 36, 40, 14, 6, C.steel),
    clockFace(0, 0, r, { rim }));
}

function bolt(x, y, s = 1, fill = C.yellow) {
  return g(`translate(${x} ${y}) scale(${s})`, P('M12 -70 L-30 6 H-2 L-14 70 L34 -14 H6 L22 -70 Z', fill), shine('M10 -60 L-18 -4 H-8 Z', 0.6));
}

function magnifier(x, y, s = 1, rot = -35) {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    rect(-12, 52, 24, 76, 10, C.wood), rect(-15, 42, 30, 18, 6, C.steel),
    circle(0, 0, 48, '#cfeeff'), circle(0, 0, 48, 'none', ' stroke-width="12" stroke="' + C.steel + '"'), circle(0, 0, 48, 'none'),
    shine('M-30 -20 q8 -22 30 -26 q-18 12 -22 30z', 0.8));
}

function cloud(x, y, s = 1, fill = '#f2f0ff', a = 1) {
  return g(`translate(${x} ${y}) scale(${s})`, `<g opacity="${a}">${P('M-70 20 C-96 20 -96 -18 -66 -18 C-62 -48 -20 -54 -6 -30 C6 -56 54 -50 54 -18 C84 -22 90 20 62 22 Z', fill)}${shine('M-60 -10 C-56 -30 -30 -38 -16 -26 C-34 -26 -46 -20 -54 -6Z', 0.7)}</g>`);
}

function card(x, y, s = 1, rot = 0, o = {}) {
  const fill = o.fill || PAPER;
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    shadow(4, 92, 46, 9, 0.2),
    rect(-50, -70, 100, 140, 14, fill),
    rect(-38, -56, 76, 60, 8, o.art || C.sky, ' stroke-width="4"'),
    o.icon || star(0, -26, 18, C.yellow, ' stroke-width="4"'),
    line('M-30 22 H30', 6, '#c9c4d9'), line('M-30 38 H18', 6, '#c9c4d9'));
}

function boot(x, y, s = 1, color = C.red) {
  return g(`translate(${x} ${y}) scale(${s})`,
    P('M-22 -60 H22 V10 C44 12 64 22 66 40 H-30 C-34 20 -26 0 -22 -10 Z', color),
    rect(-34, 36, 104, 18, 8, INK, ' stroke-width="3"'),
    line('M-22 -36 H22', 5), line('M-22 -20 H20', 5),
    shine('M-14 -54 h10 v40 h-10z', 0.5));
}

function shield(x, y, s = 1, fill = C.blue) {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 104, 70, 14),
    P('M0 -96 C40 -80 66 -78 76 -76 C76 0 52 60 0 92 C-52 60 -76 0 -76 -76 C-66 -78 -40 -80 0 -96Z', fill),
    P('M0 -70 C26 -60 44 -58 52 -56 C52 0 34 44 0 66 C-34 44 -52 0 -52 -56 C-44 -58 -26 -60 0 -70Z', 'none', ' stroke="#ffffff" stroke-width="6" opacity="0.6"'),
    star(0, -2, 34, C.yellow),
    shine('M-60 -66 C-30 -72 -10 -80 0 -84 L0 -70 C-20 -62 -40 -58 -50 -56Z', 0.5));
}

function flagOnPole(x, y, s = 1, color = C.red, wave = true) {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 6, 34, 8),
    rect(-6, -170, 12, 176, 6, C.wood), circle(0, -176, 12, C.gold),
    wave ? P('M6 -160 C40 -176 70 -144 110 -160 V-92 C70 -76 40 -108 6 -92 Z', color) : P('M6 -160 H110 V-92 H6 Z', color),
    shine('M14 -150 C40 -162 60 -140 90 -150 V-138 C60 -128 40 -150 14 -140Z', 0.45));
}

function bomb(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 64, 60, 12),
    circle(0, 0, 58, '#2d2a40'), rect(-18, -74, 36, 22, 6, C.steel),
    line('M0 -74 C10 -100 34 -100 44 -116', 7, C.wood),
    sparkle(48, -122, 18, C.yellow), sparkle(48, -122, 9, C.orange),
    shine('M-36 -26 C-30 -44 -12 -52 6 -50 C-12 -40 -24 -30 -30 -12Z', 0.35));
}

function dice(x, y, s = 1, rot = 0, pips = 5) {
  const spots = { 1: [[0, 0]], 2: [[-18, -18], [18, 18]], 3: [[-18, -18], [0, 0], [18, 18]], 4: [[-18, -18], [18, -18], [-18, 18], [18, 18]], 5: [[-18, -18], [18, -18], [0, 0], [-18, 18], [18, 18]], 6: [[-18, -20], [18, -20], [-18, 0], [18, 0], [-18, 20], [18, 20]] }[pips];
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    rect(-40, -40, 80, 80, 16, PAPER), ...spots.map(([px, py]) => `<circle cx="${px}" cy="${py}" r="8" fill="${INK}"/>`),
    shine('M-30 -34 h40 q-30 6 -36 30 z', 0.6));
}

function megaphone(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    P('M-70 -18 L20 -64 V64 L-70 18 Z', C.red), rect(-90, -22, 26, 44, 8, C.yellow),
    rect(-58, 18, 18, 46, 6, C.steel), ellipse(22, 0, 18, 66, '#ffdbe4'),
    shine('M-60 -12 L10 -50 V-40 L-54 -4Z', 0.5));
}

function lamp(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    `<path d="M-120 210 L-60 30 H60 L120 210 Z" fill="#fff6b3" opacity="0.55"/>`,
    line('M0 -60 V0', 6), P('M-60 34 C-60 -6 -30 -16 0 -16 C30 -16 60 -6 60 34 Z', C.dark), ellipse(0, 34, 22, 9, '#fff6b3', ' stroke-width="4"'));
}

function sandbag(x, y, s = 1, rot = 0) {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`, P('M-44 -18 C-50 -26 50 -26 44 -18 C54 -2 54 4 44 18 C30 26 -30 26 -44 18 C-54 6 -54 -6 -44 -18Z', '#d6b07a'), line('M-30 -6 C-10 2 10 2 30 -6', 4, '#a0794a'));
}

function wings(x, y, s = 1) {
  const wing = (dir) => P(`M0 0 C${dir * 40} -60 ${dir * 110} -70 ${dir * 140} -40 C${dir * 110} -34 ${dir * 116} -18 ${dir * 96} -8 C${dir * 110} 4 ${dir * 100} 22 ${dir * 74} 18 C${dir * 80} 32 ${dir * 50} 40 0 20 Z`, PAPER);
  return g(`translate(${x} ${y}) scale(${s})`, wing(1), wing(-1));
}

function parachute(x, y, s = 1, color = C.mint) {
  return g(`translate(${x} ${y}) scale(${s})`,
    P('M-110 0 C-110 -80 110 -80 110 0 C90 -14 74 -14 55 0 C36 -14 18 -14 0 0 C-18 -14 -36 -14 -55 0 C-74 -14 -90 -14 -110 0Z', color),
    line('M-55 0 C-30 -40 30 -40 55 0', 5, '#ffffff'), line('M-108 2 L-30 92', 4), line('M108 2 L30 92', 4), line('M0 0 V92', 4), line('M-55 2 L-14 92', 4), line('M55 2 L14 92', 4));
}

function flame(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    P('M0 -90 C30 -50 54 -30 46 10 C40 40 -40 40 -46 10 C-52 -24 -18 -40 -10 -70 C0 -50 10 -48 0 -90Z', C.orange),
    P('M0 -50 C18 -26 28 -10 22 10 C16 26 -16 26 -22 10 C-26 -6 -10 -20 0 -50Z', C.yellow, ' stroke-width="5"'));
}

function snowflake(x, y, s = 1) {
  let d = '';
  for (let i = 0; i < 6; i++) {
    const a = (i * Math.PI) / 3;
    const ex = Math.cos(a) * 22; const ey = Math.sin(a) * 22;
    d += `M0 0 L${ex.toFixed(1)} ${ey.toFixed(1)} `;
  }
  return g(`translate(${x} ${y}) scale(${s})`, line(d, 9, INK), line(d, 4, '#ffffff'));
}

function arrow(d, color = C.yellow, head = true) {
  return line(d, 16, INK) + line(d, 8, color);
}

function padlock(x, y, s = 1, open = true) {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 76, 64, 12),
    open ? line('M-34 -10 V-50 C-34 -94 34 -94 34 -50 V-40', 16, C.steel) : line('M-34 -10 V-50 C-34 -94 34 -94 34 -50 V-10', 16, C.steel),
    open ? line('M-34 -10 V-50 C-34 -94 34 -94 34 -50 V-40', 6, '#c9d2e6') : '',
    rect(-56, -14, 112, 86, 14, C.gold),
    rect(-38, 8, 76, 30, 8, INK, ' stroke-width="3"'),
    text(0, 32, '7·3·1', C.mint, 24, ' stroke-width="0"'),
    shine('M-46 -6 h30 q-20 10 -24 40 h-6z', 0.45));
}

function radarScreen(x, y, r) {
  return g(`translate(${x} ${y})`,
    shadow(0, r + 10, r * 0.9, 12),
    circle(0, 0, r, '#0e3b2c'),
    circle(0, 0, r * 0.66, 'none', ' stroke="#42e3a1" stroke-width="3" opacity="0.6"'),
    circle(0, 0, r * 0.33, 'none', ' stroke="#42e3a1" stroke-width="3" opacity="0.6"'),
    `<path d="M0 0 L${r * 0.98} ${-r * 0.2} A${r} ${r} 0 0 0 ${r * 0.55} ${-r * 0.83} Z" fill="#42e3a1" opacity="0.45"/>`,
    line(`M0 0 L${r * 0.98} ${-r * 0.2}`, 5, '#7dffcb'),
    `<circle cx="${r * 0.45}" cy="${-r * 0.4}" r="9" fill="${C.red}"/>`, `<circle cx="${-r * 0.35}" cy="${r * 0.3}" r="7" fill="#7dffcb"/>`,
    circle(0, 0, r, 'none'));
}

function sonarArcs(x, y, n = 4, color = '#9fe6ff') {
  let out = '';
  for (let i = 1; i <= n; i++) out += `<path d="M${x - i * 34} ${y - i * 8} A${i * 36} ${i * 22} 0 0 1 ${x + i * 34} ${y - i * 8}" fill="none" stroke="${color}" stroke-width="8" stroke-linecap="round" opacity="${1 - i * 0.18}"/>`;
  return out;
}

function drone(x, y, s = 1) {
  const rotor = (rx) => ellipse(rx, -24, 30, 7, '#cfe4ff', ' stroke-width="4"') + line(`M${rx} -24 V-8`, 5);
  return g(`translate(${x} ${y}) scale(${s})`,
    `<path d="M-30 30 L-110 220 H110 L30 30Z" fill="#fff6b3" opacity="0.4"/>`,
    line('M-60 -8 H60', 9), rotor(-62), rotor(62), rect(-34, -12, 68, 40, 14, C.steel), circle(0, 12, 12, C.red, ' stroke-width="4"'));
}

function binoculars(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    rect(-60, -30, 50, 80, 18, C.dark), rect(10, -30, 50, 80, 18, C.dark), rect(-14, -16, 28, 30, 8, C.steel),
    circle(-35, 50, 22, '#9fd8ff'), circle(35, 50, 22, '#9fd8ff'), shine('M-48 40 q6 -10 16 -12 q-8 8 -10 18z', 0.8), shine('M22 40 q6 -10 16 -12 q-8 8 -10 18z', 0.8));
}

function crystalBall(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 92, 70, 12),
    P('M-60 92 L-40 50 H40 L60 92 Z', C.wood),
    circle(0, 0, 70, '#c9b6ff'),
    `<circle cx="0" cy="0" r="54" fill="#ffffff" opacity="0.25"/>`,
    chip(0, 34, 0.42, { face: 'chevron', noShadow: true }),
    shine('M-48 -24 C-42 -50 -14 -62 8 -60 C-18 -50 -36 -36 -42 -12Z', 0.75));
}

function folder(x, y, s = 1, rot = 0, stamp = 'TOP SECRET') {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    P('M-90 -60 H-30 L-18 -46 H90 V70 H-90 Z', '#f2c66d'),
    P('M-90 -30 H90 V70 H-90 Z', '#ffd98a'),
    text(0, 30, stamp, C.red, 24, ' stroke-width="0" transform="rotate(-8)"'),
    `<rect x="-62" y="6" width="124" height="34" rx="6" fill="none" stroke="${C.red}" stroke-width="5" transform="rotate(-8)"/>`);
}

function paper(x, y, s = 1, rot = 0) {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`, rect(-28, -36, 56, 72, 6, PAPER, ' stroke-width="5"'), line('M-16 -18 H16', 5, '#c9c4d9'), line('M-16 -4 H16', 5, '#c9c4d9'), line('M-16 10 H8', 5, '#c9c4d9'));
}

function bell(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    P('M-62 40 C-60 -10 -46 -64 0 -64 C46 -64 60 -10 62 40 C72 46 72 58 62 60 H-62 C-72 58 -72 46 -62 40Z', C.gold),
    circle(0, 72, 14, C.gold), rect(-10, -82, 20, 20, 6, C.steel),
    shine('M-40 -30 C-34 -50 -20 -58 -6 -58 C-24 -46 -30 -30 -32 -10Z', 0.55),
    `<path d="M-96 -40 q-16 26 0 52" fill="none" stroke="#fff" stroke-width="8" stroke-linecap="round"/><path d="M96 -40 q16 26 0 52" fill="none" stroke="#fff" stroke-width="8" stroke-linecap="round"/>`);
}

function portal(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    ellipse(0, 0, 110, 40, '#2a1660'), ellipse(0, 0, 84, 30, C.purple, ' stroke-width="5"'), ellipse(0, 0, 56, 20, '#d4b8ff', ' stroke-width="5"'),
    sparkles([[-120, -60, 14, C.yellow], [120, -40, 12, C.white], [90, -90, 9, C.pink]]));
}

function barricade(x, y, s = 1) {
  const stripes = (bx, by) => {
    let out = '';
    for (let i = 0; i < 5; i++) out += `<path d="M${bx - 78 + i * 38} ${by - 16} l18 0 l-14 32 l-18 0z" fill="${C.red}"/>`;
    return out;
  };
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 76, 120, 14),
    rect(-90, -40, 16, 116, 6, C.wood), rect(74, -40, 16, 116, 6, C.wood),
    rect(-110, -40, 220, 34, 8, PAPER), stripes(10, -23), rect(-110, -40, 220, 34, 8, 'none'),
    rect(-110, 10, 220, 34, 8, PAPER), stripes(10, 27), rect(-110, 10, 220, 34, 8, 'none'));
}

function cone(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`, rect(-36, 40, 72, 14, 5, C.orange), P('M-26 40 L-8 -50 H8 L26 40 Z', C.orange), P('M-19 6 L-13 -18 H13 L19 6Z', PAPER, ' stroke-width="4"'));
}

function swirl(x, y, s = 1, color = C.sand, dark = '#b98a3f') {
  return g(`translate(${x} ${y}) scale(${s})`,
    ellipse(0, 0, 130, 46, color),
    `<path d="M-90 0 C-80 -26 60 -30 80 -4 C90 12 40 24 0 20 C-30 18 -50 4 -30 -6 C-10 -14 30 -12 34 0" fill="none" stroke="${dark}" stroke-width="7" stroke-linecap="round"/>`);
}

function mine(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    ellipse(0, 18, 100, 26, '#6b8f3c'),
    P('M-64 10 C-64 -24 64 -24 64 10 Z', '#3a3a4a'), rect(-70, 4, 140, 16, 6, '#2d2a40'),
    circle(0, -22, 12, C.red, ' stroke-width="4"'),
    `<circle cx="0" cy="-22" r="26" fill="${C.red}" opacity="0.3"/>`,
    line('M-80 0 l-12 -18 M-60 -2 l-4 -22 M70 -2 l10 -20 M86 4 l18 -10', 5, '#4f7a2a'));
}

function ice(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    poly([[-80, 40], [-90, -60], [-40, -120], [50, -128], [92, -70], [86, 40]], '#bfeaff', ' opacity="0.85"'),
    shine('M-70 -50 L-40 -110 L-20 -108 L-52 -40Z', 0.7), shine('M60 -100 L80 -70 L70 -60 L50 -94Z', 0.6));
}

function smokePuff(x, y, s = 1, fill = '#d9d4ee') {
  return g(`translate(${x} ${y}) scale(${s})`, P('M-50 20 C-74 18 -72 -16 -46 -16 C-44 -42 -6 -48 6 -26 C18 -46 52 -40 50 -14 C74 -14 74 20 50 22 Z', fill), shine('M-40 -8 C-38 -26 -16 -32 -4 -22 C-20 -22 -30 -16 -34 -4Z', 0.6));
}

function hand(x, y, s = 1, rot = 0, fill = '#ffd7b5') {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    P('M-40 40 C-50 10 -46 -20 -30 -34 C-26 -50 -10 -50 -8 -36 C-6 -56 12 -56 14 -38 C18 -54 34 -50 34 -34 C40 -46 56 -40 52 -22 C50 10 44 30 30 46 Z', fill),
    rect(-46, 40, 84, 26, 8, C.blue));
}

function helmet(x, y, s = 1, fill = '#6b8f3c') {
  return g(`translate(${x} ${y}) scale(${s})`, P('M-50 10 C-50 -40 50 -40 50 10 Z', fill), rect(-60, 4, 120, 14, 7, fill), shine('M-34 -10 C-30 -26 -14 -32 0 -32 C-16 -24 -24 -16 -26 -4Z', 0.4));
}

function cup(x, y, s = 1, rot = 0, fill = C.red) {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`, P('M-42 -50 H42 L56 50 H-56 Z', fill), rect(-62, 44, 124, 16, 8, fill), shine('M-30 -40 h12 l-6 80 h-12z', 0.4));
}

function confetti(list) {
  return list.map(([x, y, r, c]) => `<rect x="${x}" y="${y}" width="14" height="8" rx="2" fill="${c}" stroke="${INK}" stroke-width="2.5" transform="rotate(${r} ${x + 7} ${y + 4})"/>`).join('');
}

function badgeText(x, y, label, fill = C.mint, size = 34) {
  const w = label.length * size * 0.56 + 30;
  return g(`translate(${x} ${y}) rotate(-6)`, rect(-w / 2, -size * 0.8, w, size * 1.15, size * 0.5, fill), text(0, size * 0.18, label, C.white, size, ' stroke-width="6"'));
}

function piggy(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 70, 90, 14),
    rect(-60, 36, 22, 34, 8, '#ff9fbf'), rect(36, 36, 22, 34, 8, '#ff9fbf'),
    ellipse(0, 0, 96, 66, '#ffb3cc'),
    P('M-50 -50 L-40 -86 L-14 -60 Z', '#ff9fbf'), P('M14 -62 L34 -90 L46 -54 Z', '#ff9fbf'),
    ellipse(90, 8, 22, 18, '#ff8fb4'), circle(84, 6, 4, INK, ' stroke-width="1"'), circle(96, 6, 4, INK, ' stroke-width="1"'),
    circle(52, -22, 7, INK, ' stroke-width="1"'),
    rect(-26, -64, 52, 10, 5, INK, ' stroke-width="2"'),
    P('M-96 0 C-112 -6 -116 12 -104 16 C-96 20 -92 8 -100 6', 'none', ' stroke-width="6"'),
    shine('M-60 -40 C-40 -58 -10 -62 10 -60 C-20 -52 -40 -42 -52 -26Z', 0.5));
}

function coin(x, y, r = 30, face = 'star', fill = C.gold) {
  let icon = star(0, 0, r * 0.5, C.yellow, ' stroke-width="4"');
  if (face === 'clock') icon = circle(0, 0, r * 0.62, PAPER, ' stroke-width="4"') + line(`M0 0 V${-r * 0.42} M0 0 L${r * 0.3} ${r * 0.1}`, 5);
  if (face === 'blank') icon = '';
  return g(`translate(${x} ${y})`, circle(0, 0, r, fill), circle(0, 0, r * 0.8, 'none', ' stroke="#fff3b0" stroke-width="4"'), icon,
    shine(`M${-r * 0.6} ${-r * 0.3} q${r * 0.2} ${-r * 0.4} ${r * 0.6} ${-r * 0.45} q${-r * 0.4} ${r * 0.15} ${-r * 0.5} ${r * 0.4}z`, 0.6));
}

function eagleHead(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    P('M-90 120 C-100 40 -80 -40 -20 -70 C30 -92 80 -70 96 -30 C104 -10 96 6 80 10 C60 40 40 80 40 120 Z', '#7a5233'),
    P('M-60 -30 C-40 -76 40 -92 80 -50 C96 -32 92 -8 70 -4 C40 0 10 -10 -20 0 C-40 6 -60 -6 -60 -30Z', PAPER),
    P('M70 -40 C110 -40 132 -20 128 14 C120 0 104 -6 86 -2 C82 -16 76 -28 70 -40Z', C.yellow),
    P('M86 -2 C100 -6 114 0 122 10 C108 12 96 10 86 6Z', '#e0a400', ' stroke-width="4"'),
    circle(36, -40, 15, C.yellow, ' stroke-width="5"'), circle(40, -40, 7, INK, ' stroke-width="1"'), circle(43, -43, 2.5, '#fff', ' stroke-width="0"'),
    line('M14 -58 L54 -56', 7),
    line('M-50 40 L-20 30 M-60 70 L-28 62 M-40 100 L-10 92', 5, '#5a3a22'));
}

function headphones(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    line('M-70 20 C-70 -70 70 -70 70 20', 18, INK), line('M-70 20 C-70 -70 70 -70 70 20', 9, C.steel),
    rect(-96, 0, 44, 70, 18, C.dark), rect(52, 0, 44, 70, 18, C.dark),
    rect(-84, 12, 22, 46, 10, C.pink, ' stroke-width="4"'), rect(62, 12, 22, 46, 10, C.pink, ' stroke-width="4"'));
}

function satellite(x, y, s = 1, rot = -20) {
  const panel = (px) => g(`translate(${px} 0)`, rect(-46, -22, 92, 44, 4, '#3d6bd6'), line('M-46 0 H46 M-15 -22 V22 M15 -22 V22', 3, '#9fc2ff'));
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    line('M-60 0 H60', 8), panel(-104), panel(104),
    rect(-34, -30, 68, 60, 12, C.gold), circle(0, 0, 14, C.white, ' stroke-width="4"'),
    P('M-14 30 L0 52 L14 30 Z', C.steel, ' stroke-width="4"'), circle(0, 58, 8, C.red, ' stroke-width="3"'));
}

function polygraph(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 70, 120, 14),
    rect(-120, -10, 240, 76, 14, C.steel),
    rect(-104, -60, 208, 70, 6, PAPER, ' stroke-width="5"'),
    line('M-96 -26 L-70 -26 L-60 -48 L-48 -4 L-36 -40 L-24 -18 L-10 -26 L20 -26 L30 -56 L42 6 L54 -30 L66 -22 L96 -22', 5, C.red),
    rect(-90, 14, 40, 34, 8, C.dark, ' stroke-width="4"'), circle(70, 30, 16, C.mint, ' stroke-width="5"'), circle(26, 30, 10, C.yellow, ' stroke-width="4"'));
}

function net(x, y, s = 1, rot = -25) {
  let mesh = '';
  for (let i = -3; i <= 3; i++) mesh += `<path d="M${i * 16} -54 L${i * 12} 40" stroke="#fff" stroke-width="3" opacity="0.85"/>`;
  for (let j = -2; j <= 2; j++) mesh += `<path d="M-52 ${j * 18} Q0 ${j * 18 + 10} 52 ${j * 18}" fill="none" stroke="#fff" stroke-width="3" opacity="0.85"/>`;
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    rect(-8, 56, 16, 150, 6, C.wood),
    ellipse(0, -60, 60, 18, 'none', ' stroke-width="9" stroke="' + C.steel + '"'),
    `<path d="M-58 -60 Q-50 50 0 60 Q50 50 58 -60" fill="#ffffff" opacity="0.18"/>`, mesh,
    P('M-58 -60 Q-50 50 0 60 Q50 50 58 -60', 'none', ' stroke-width="5"'),
    ellipse(0, -60, 60, 18, 'none', ' stroke-width="5"'));
}

function polaroid(x, y, s = 1, rot = 0, inner = '') {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    shadow(6, 112, 80, 10, 0.2),
    rect(-84, -100, 168, 200, 8, PAPER),
    rect(-68, -84, 136, 130, 4, '#3a3358', ' stroke-width="4"'), inner);
}

function tornado(x, y, s = 1) {
  const bands = [[-110, -100, 110, 24], [-86, -54, 86, 20], [-64, -14, 64, 17], [-44, 22, 44, 14], [-28, 54, 28, 11], [-16, 80, 16, 8]];
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 104, 50, 10),
    ...bands.map(([x1, by, x2, ry]) => ellipse((x1 + x2) / 2 + (by % 3) * 4, by, (x2 - x1) / 2, ry, '#d9d4ee')),
    ...bands.map(([x1, by, x2, ry]) => `<path d="M${x1 + 14} ${by} q${(x2 - x1) / 2 - 14} ${ry * 0.9} ${x2 - x1 - 28} 0" fill="none" stroke="#a79fc8" stroke-width="4" stroke-linecap="round"/>`));
}

function drum(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 86, 86, 14),
    rect(-80, -30, 160, 110, 16, C.red),
    `<path d="M-80 0 L-40 70 L0 0 L40 70 L80 0" fill="none" stroke="${C.yellow}" stroke-width="7"/>`,
    ellipse(0, -30, 80, 26, '#f5ecd7'), rect(-86, 70, 172, 16, 8, C.gold),
    line('M-70 -110 L-20 -40', 10, C.wood), circle(-70, -110, 12, PAPER, ' stroke-width="5"'),
    line('M70 -110 L20 -40', 10, C.wood), circle(70, -110, 12, PAPER, ' stroke-width="5"'));
}

function crack(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    P('M-200 30 L-120 10 L-60 30 L0 0 L60 26 L130 8 L200 28 V70 H-200 Z', '#8a6a4a'),
    P('M-150 26 L-110 40 L-90 22 L-60 52 L-30 30 L0 60 L30 30 L56 54 L90 26 L120 44 L160 22', '#2a1f33', ' stroke-width="5"'));
}

function rewindIcon(x, y, s = 1, fill = C.yellow) {
  return g(`translate(${x} ${y}) scale(${s})`,
    P('M0 -50 L-70 0 L0 50 Z', fill), P('M70 -50 L0 0 L70 50 Z', fill),
    shine('M-4 -36 L-44 -6 L-36 -2 L-4 -22Z', 0.5));
}

function watchtower(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 150, 80, 12),
    line('M-56 150 L-30 -10 M56 150 L30 -10 M-48 100 L48 60 M48 100 L-48 60', 10, C.wood),
    rect(-66, -50, 132, 46, 8, C.wood), P('M-80 -50 L0 -110 L80 -50 Z', C.red),
    rect(-44, -44, 88, 24, 6, C.dark, ' stroke-width="4"'),
    circle(-14, -32, 7, '#9fd8ff', ' stroke-width="3"'), circle(14, -32, 7, '#9fd8ff', ' stroke-width="3"'));
}

function barbedCoil(x, y, w = 300, s = 1) {
  let barbs = '';
  for (let i = 0; i <= w; i += 30) barbs += `<path d="M${i - w / 2 - 8} -8 l16 16 M${i - w / 2 + 8} -8 l-16 16" stroke="${C.steel}" stroke-width="5" stroke-linecap="round"/>`;
  let loops = '';
  for (let i = 0; i < w; i += 40) loops += `<ellipse cx="${i - w / 2 + 20}" cy="0" rx="22" ry="34" fill="none" stroke="${INK}" stroke-width="9"/><ellipse cx="${i - w / 2 + 20}" cy="0" rx="22" ry="34" fill="none" stroke="${C.steel}" stroke-width="4"/>`;
  return g(`translate(${x} ${y}) scale(${s})`, loops, line(`M${-w / 2} 0 H${w / 2}`, 9), line(`M${-w / 2} 0 H${w / 2}`, 4, C.steel), barbs);
}

function waves(x, y, w = 420, s = 1, fill = '#5fb4ff') {
  let top = `M${-w / 2} 0`;
  for (let i = 0; i < w; i += 60) top += ' q15 -26 30 0 q15 26 30 0';
  return g(`translate(${x} ${y}) scale(${s})`, P(`${top} V140 H${-w / 2} Z`, fill),
    `<path d="${top}" transform="translate(0 18)" fill="none" stroke="#d6f0ff" stroke-width="4" opacity="0.8"/>`);
}

function radio(x, y, s = 1) {
  let grille = '';
  for (let i = 0; i < 5; i++) grille += line(`M-60 ${-18 + i * 12} H0`, 4, '#4a4170');
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 70, 100, 12),
    line('M40 -50 L80 -130', 7), circle(80, -134, 8, C.red, ' stroke-width="4"'),
    rect(-100, -50, 200, 116, 18, '#6b8f3c'), rect(-80, -34, 92, 76, 10, '#cfd9a8', ' stroke-width="5"'), grille,
    circle(56, -10, 18, C.gold, ' stroke-width="5"'), circle(56, 34, 12, C.steel, ' stroke-width="4"'));
}

function noSign(x, y, r = 90) {
  return g(`translate(${x} ${y})`, circle(0, 0, r, 'none', ` stroke="${INK}" stroke-width="30"`), circle(0, 0, r, 'none', ` stroke="${C.red}" stroke-width="18"`),
    line(`M${-r * 0.7} ${r * 0.7} L${r * 0.7} ${-r * 0.7}`, 30, INK), line(`M${-r * 0.7} ${r * 0.7} L${r * 0.7} ${-r * 0.7}`, 18, C.red));
}

function leaf(x, y, s = 1, rot = 0, fill = '#5aa83a') {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`, P('M0 -30 C24 -20 28 14 0 30 C-28 14 -24 -20 0 -30Z', fill, ' stroke-width="5"'), line('M0 -24 V26', 3, '#2f6b1f'));
}

function bunkerDome(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 30, 160, 16),
    P('M-150 30 C-150 -110 150 -110 150 30 Z', '#a7adb5'),
    rect(-70, -40, 140, 26, 12, '#2d2a40', ' stroke-width="5"'),
    line('M-120 -30 C-90 -70 -40 -86 0 -88', 6, '#cfd4da'),
    sandbag(-130, 30, 0.9), sandbag(-60, 38, 0.9), sandbag(20, 38, 0.9), sandbag(100, 32, 0.9, 6));
}

function medkit(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 76, 100, 12),
    rect(-34, -78, 68, 26, 10, C.dark),
    rect(-100, -58, 200, 130, 18, PAPER),
    rect(-18, -40, 36, 96, 6, C.mint, ' stroke-width="5"'), rect(-48, -10, 96, 36, 6, C.mint, ' stroke-width="5"'),
    shine('M-90 -48 h70 q-50 10 -64 40 h-6z', 0.6));
}

function medal(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    P('M-34 -110 L-6 -30 L6 -30 L34 -110 Z', C.blue), P('M-34 -110 L-14 -110 L4 -40 Z', C.red, ' stroke-width="4"'),
    circle(0, 0, 42, C.gold), star(0, 0, 26, C.yellow, ' stroke-width="4"'),
    shine('M-26 -18 q6 -16 22 -20 q-14 8 -16 24z', 0.6));
}

function crate(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    rect(-60, -50, 120, 100, 10, '#c98a4b'),
    line('M-60 -50 L60 50 M60 -50 L-60 50', 6, '#8a5a2e'), rect(-60, -50, 120, 100, 10, 'none'),
    rect(-24, -20, 48, 40, 8, PAPER, ' stroke-width="4"'), text(0, 14, '?', C.purple, 34, ' stroke-width="5"'));
}

function mask(x, y, s = 1, fill = INK) {
  return g(`translate(${x} ${y}) scale(${s})`, P('M-56 -10 C-50 -30 -10 -30 0 -16 C10 -30 50 -30 56 -10 C58 10 30 18 16 6 C8 0 -8 0 -16 6 C-30 18 -58 10 -56 -10Z', fill, ' stroke-width="4"'),
    ellipse(-26, -6, 10, 7, '#fff', ' stroke-width="2"'), ellipse(26, -6, 10, 7, '#fff', ' stroke-width="2"'));
}

function heatGrid(x, y, s = 1) {
  const cols = [['#ffd166', '#ff8a3d'], ['#ff5a5f', '#c41d4c'], ['#7cc4ff', '#3d8bff']];
  let out = '';
  cols.forEach(([a, b], i) => {
    out += rect(-150 + i * 100, -90, 100, 180, 0, a, ' stroke-width="5"');
    out += `<ellipse cx="${-100 + i * 100}" cy="${-10 + (i - 1) * 20}" rx="${30 + (i === 1 ? 14 : 0)}" ry="${30 + (i === 1 ? 14 : 0)}" fill="${b}" opacity="0.85"/>`;
  });
  return g(`translate(${x} ${y}) scale(${s})`, shadow(0, 104, 150, 12), out, rect(-150, -90, 300, 180, 10, 'none', ' stroke-width="7"'));
}

function thermometer(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`, rect(-14, -90, 28, 130, 14, PAPER), rect(-6, -40, 12, 80, 6, C.red, ' stroke-width="0"'), circle(0, 52, 24, C.red));
}

function tripPegs(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    P('M-170 10 L-160 -50 L-150 10 Z', C.wood), P('M150 10 L160 -50 L170 10 Z', C.wood),
    line('M-160 -36 L160 -36', 8, INK), line('M-160 -36 L160 -36', 3, '#e9e2ff'),
    sparkle(0, -36, 12, C.yellow));
}

function springCoil(x, y, s = 1, color = C.mint) {
  let d = 'M-40 0';
  for (let i = 0; i < 5; i++) d += ` C-40 ${-12 - i * 22} 40 ${-12 - i * 22} 40 ${-22 - i * 22} M40 ${-22 - i * 22} C40 ${-32 - i * 22} -40 ${-32 - i * 22} -40 ${-44 - i * 22}`;
  return g(`translate(${x} ${y}) scale(${s})`, rect(-56, -8, 112, 20, 8, C.steel), line(d, 13, INK), line(d, 6, color));
}

function mirror(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 120, 70, 12),
    rect(-10, 70, 20, 50, 6, C.wood), ellipse(0, 0, 76, 100, C.gold), ellipse(0, 0, 60, 84, '#cfeeff', ' stroke-width="5"'),
    shine('M-40 -50 q10 -26 34 -30 q-22 14 -26 40z', 0.8), shine('M20 30 q10 -10 22 -12 q-8 10 -10 22z', 0.6));
}

function detector(x, y, s = 1, rot = -30) {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    rect(-8, -150, 16, 170, 6, C.steel), rect(-20, -150, 40, 30, 8, C.dark), circle(0, -135, 6, C.red, ' stroke-width="3"'),
    ellipse(0, 30, 54, 18, C.yellow), ellipse(0, 30, 34, 10, 'none', ' stroke-width="4"'));
}

function dynamite(x, y, s = 1, rot = 0) {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    rect(-54, -40, 34, 96, 10, C.red), rect(-17, -40, 34, 96, 10, C.red), rect(20, -40, 34, 96, 10, C.red),
    rect(-60, -6, 120, 18, 6, C.wood),
    line('M0 -40 C10 -70 34 -70 40 -96', 6, INK), sparkle(42, -102, 16, C.yellow), sparkle(42, -102, 8, C.orange));
}

function bubble(x, y, r, a = 0.9) {
  return `<circle cx="${x}" cy="${y}" r="${r}" fill="#dff7ff" fill-opacity="0.55" stroke="${INK}" stroke-width="4" opacity="${a}"/>` + `<path d="M${x - r * 0.5} ${y - r * 0.2} q${r * 0.1} ${-r * 0.4} ${r * 0.45} ${-r * 0.5}" fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round"/>`;
}

function tape(x1, y1, x2, y2, label = '') {
  const cx = (x1 + x2) / 2;
  const cy = (y1 + y2) / 2;
  const ang = (Math.atan2(y2 - y1, x2 - x1) * 180) / Math.PI;
  const len = Math.hypot(x2 - x1, y2 - y1);
  return g(`translate(${cx} ${cy}) rotate(${ang})`, rect(-len / 2, -16, len, 32, 4, C.red, ' stroke-width="5"'),
    label ? text(0, 9, label, C.white, 22, ' stroke-width="4"') : '');
}

function gust(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    `<path d="M-120 -30 H40 C80 -30 80 -80 44 -80 C20 -80 16 -54 34 -50" fill="none" stroke="${INK}" stroke-width="16" stroke-linecap="round"/>`,
    `<path d="M-120 -30 H40 C80 -30 80 -80 44 -80 C20 -80 16 -54 34 -50" fill="none" stroke="#fff" stroke-width="8" stroke-linecap="round"/>`,
    `<path d="M-90 20 H70 C110 20 110 66 74 66 C50 66 46 42 64 38" fill="none" stroke="${INK}" stroke-width="16" stroke-linecap="round"/>`,
    `<path d="M-90 20 H70 C110 20 110 66 74 66 C50 66 46 42 64 38" fill="none" stroke="#fff" stroke-width="8" stroke-linecap="round"/>`);
}

function thought(x, y, s = 1, inner = '') {
  return g(`translate(${x} ${y}) scale(${s})`,
    circle(-70, 100, 10, PAPER, ' stroke-width="5"'), circle(-50, 78, 16, PAPER, ' stroke-width="5"'),
    P('M-60 20 C-90 20 -96 -20 -66 -26 C-70 -60 -20 -74 0 -50 C20 -78 76 -66 70 -30 C100 -28 100 18 70 22 C60 46 -40 50 -60 20Z', PAPER),
    inner);
}

function hill(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`, P('M-200 60 C-120 -60 120 -60 200 60 Z', '#7fcf5a'),
    `<path d="M-120 20 q12 -8 20 0 M60 0 q12 -8 20 0 M-20 -20 q12 -8 20 0" fill="none" stroke="#3f8a2a" stroke-width="5" stroke-linecap="round"/>`);
}

// Fifth wave ------------------------------------------------------------------------------------------

// A spinning prize wheel on a stand with a pointer at the top.
function wheel(x, y, r, colors, s = 1) {
  let slices = '';
  const n = colors.length;
  for (let i = 0; i < n; i++) {
    const a1 = (i * 2 * Math.PI) / n - Math.PI / 2;
    const a2 = ((i + 1) * 2 * Math.PI) / n - Math.PI / 2;
    slices += `<path d="M0 0 L${(Math.cos(a1) * r).toFixed(1)} ${(Math.sin(a1) * r).toFixed(1)} A${r} ${r} 0 0 1 ${(Math.cos(a2) * r).toFixed(1)} ${(Math.sin(a2) * r).toFixed(1)} Z" fill="${colors[i]}" stroke="${INK}" stroke-width="4"/>`;
  }
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, r + 34, r * 0.8, 12),
    P(`M-16 ${r - 6} L-40 ${r + 34} H40 L16 ${r - 6} Z`, C.wood),
    g('rotate(12)', slices), circle(0, 0, r, 'none'), circle(0, 0, r * 0.18, C.gold, ' stroke-width="5"'),
    P(`M-16 ${-r - 18} H16 L0 ${-r + 12} Z`, C.red, ' stroke-width="5"'),
    shine(`M${-r * 0.7} ${-r * 0.35} q${r * 0.2} ${-r * 0.4} ${r * 0.6} ${-r * 0.5} q${-r * 0.4} ${r * 0.2} ${-r * 0.5} ${r * 0.5}z`, 0.35));
}

// A stamp-like round seal with a word.
function stamp(x, y, word, color = C.red, rot = -12, s = 1) {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    `<rect x="-86" y="-30" width="172" height="60" rx="10" fill="none" stroke="${color}" stroke-width="7"/>`,
    text(0, 14, word, color, 38, ' stroke-width="0"'));
}

// A measuring ruler standing upright, with ticks.
function ruler(x, y, h = 220, s = 1) {
  let ticks = '';
  for (let i = 0; i <= 10; i++) ticks += line(`M${-14} ${-h / 2 + 12 + i * ((h - 24) / 10)} h${i % 5 === 0 ? 22 : 12}`, 4);
  return g(`translate(${x} ${y}) scale(${s})`, rect(-18, -h / 2, 44, h, 6, C.yellow), ticks);
}

// A wooden sign on a post.
function signPost(x, y, words, s = 1, fill = C.yellow) {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 96, 60, 10),
    rect(-10, -20, 20, 116, 6, C.wood),
    rect(-120, -110, 240, 96, 12, fill),
    ...words.map((w, i) => text(0, -70 + i * 40 + (words.length === 1 ? 22 : 0), w, C.red, 36, ' stroke-width="0"')),
    shine('M-108 -100 h120 q-80 10 -112 40z', 0.4));
}

// A camping lantern with a glow.
function lantern(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    `<circle cx="0" cy="0" r="120" fill="#fff6b3" opacity="0.35"/>`,
    line('M-26 -84 C-26 -120 26 -120 26 -84', 7),
    rect(-40, -86, 80, 18, 6, C.dark), rect(-40, 62, 80, 18, 6, C.dark),
    rect(-34, -70, 68, 134, 12, '#fff3a8'), flame(0, 30, 0.42),
    line('M-34 -40 V40 M34 -40 V40', 6, C.dark));
}

// A searchlight on a stand with its beam toward (bx, by).
function searchlight(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    `<path d="M20 -40 L400 -250 L430 -120 L30 -10 Z" fill="#fff6b3" opacity="0.45"/>`,
    shadow(0, 70, 70, 12),
    P('M-40 70 L-14 0 H14 L40 70 Z', C.dark),
    g('rotate(-28)', rect(-50, -46, 92, 70, 16, C.steel), ellipse(42, -11, 14, 36, '#fff6b3', ' stroke-width="5"')));
}

// A gravestone (cartoon) with a word.
function grave(x, y, s = 1, word = '?') {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 70, 60, 10),
    P('M-46 70 V-20 C-46 -70 46 -70 46 -20 V70 Z', '#b9c2d6'),
    text(0, 10, word, '#6b7590', 34, ' stroke-width="0"'),
    shine('M-34 -20 C-34 -48 -10 -58 6 -58 C-14 -50 -24 -36 -26 -20Z', 0.5));
}

// A clipboard with a checklist.
function clipboard(x, y, s = 1, rot = 0) {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    shadow(0, 110, 80, 10),
    rect(-80, -100, 160, 200, 12, C.wood), rect(-66, -80, 132, 170, 6, PAPER, ' stroke-width="5"'),
    rect(-30, -112, 60, 28, 8, C.steel),
    ...[0, 1, 2, 3].map((i) => line(`M-50 ${-46 + i * 36} l10 10 l18 -20`, 6, C.mint) + line(`M-8 ${-42 + i * 36} H50`, 6, '#c9c4d9')));
}

// A gift box with a ribbon.
function giftBox(x, y, s = 1, fill = C.pink) {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 64, 80, 12),
    rect(-70, -20, 140, 84, 8, fill), rect(-78, -44, 156, 30, 8, fill),
    rect(-12, -44, 24, 108, 4, C.yellow, ' stroke-width="5"'),
    P('M0 -44 C-40 -90 -70 -60 -40 -46 Z', C.yellow, ' stroke-width="5"'), P('M0 -44 C40 -90 70 -60 40 -46 Z', C.yellow, ' stroke-width="5"'));
}

// An umbrella.
function umbrella(x, y, s = 1, fill = C.blue) {
  return g(`translate(${x} ${y}) scale(${s})`,
    P('M-110 0 C-110 -90 110 -90 110 0 C90 -16 74 -16 55 0 C36 -16 18 -16 0 0 C-18 -16 -36 -16 -55 0 C-74 -16 -90 -16 -110 0Z', fill),
    line('M0 -86 V-100', 8), line('M0 0 V96 C0 116 -26 116 -26 98', 8));
}

// A brick wall.
function bricks(x, y, w = 360, h = 120, s = 1) {
  let rows = '';
  for (let r = 0; r < h / 30; r++) {
    for (let c = -1; c < w / 60 + 1; c++) {
      const bx = -w / 2 + c * 60 + (r % 2 ? 30 : 0);
      if (bx + 60 < -w / 2 || bx > w / 2) continue;
      rows += `<rect x="${Math.max(bx, -w / 2)}" y="${-h / 2 + r * 30}" width="${Math.min(bx + 60, w / 2) - Math.max(bx, -w / 2)}" height="30" fill="#c8553d" stroke="${INK}" stroke-width="4"/>`;
    }
  }
  return g(`translate(${x} ${y}) scale(${s})`, shadow(0, h / 2 + 10, w / 2, 12), rows, rect(-w / 2, -h / 2, w, h, 4, 'none'));
}

// A chain of links between two points (horizontal).
function chainLinks(x, y, n = 4, s = 1) {
  let links = '';
  for (let i = 0; i < n; i++) links += ellipse(i * 52 - (n - 1) * 26, 0, 34, 20, 'none', ` stroke="${C.steel}" stroke-width="12"`) + ellipse(i * 52 - (n - 1) * 26, 0, 34, 20, 'none', ' stroke-width="4"');
  return g(`translate(${x} ${y}) scale(${s})`, links);
}

// A broom.
function broom(x, y, s = 1, rot = 30) {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    rect(-7, -150, 14, 160, 6, C.wood),
    P('M-40 10 H40 L56 90 H-56 Z', C.yellow),
    line('M-30 30 L-38 86 M-10 30 L-12 86 M10 30 L12 86 M30 30 L38 86', 4, '#c99a1f'), rect(-44, 4, 88, 18, 6, C.red));
}

// A tiny listening bug: a round mic with antenna and little legs.
function listeningBug(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    line('M-24 14 l-18 16 M24 14 l18 16 M-26 0 l-22 0 M26 0 l22 0', 5),
    line('M0 -28 V-56', 5), circle(0, -60, 7, C.red, ' stroke-width="3"'),
    circle(0, 0, 30, C.dark), circle(0, 0, 16, C.steel, ' stroke-width="4"'));
}

// A horseshoe magnet.
function magnet(x, y, s = 1, rot = 0) {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    P('M-60 -60 V10 C-60 80 60 80 60 10 V-60 H28 V10 C28 40 -28 40 -28 10 V-60 Z', C.red),
    rect(-60, -80, 32, 22, 4, PAPER), rect(28, -80, 32, 22, 4, PAPER));
}

// A strongbox.
function strongbox(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 70, 100, 12),
    rect(-96, -54, 192, 124, 14, C.steel), rect(-96, -54, 192, 34, 14, '#a9b5cc'),
    circle(0, 18, 26, C.gold, ' stroke-width="5"'), line('M0 18 L0 0 M0 18 L14 26', 5),
    rect(-80, 40, 22, 22, 4, C.dark, ' stroke-width="3"'), rect(58, 40, 22, 22, 4, C.dark, ' stroke-width="3"'));
}

// A flower.
function flower(x, y, s = 1, fill = C.pink) {
  let petals = '';
  for (let i = 0; i < 6; i++) petals += ellipse(Math.cos((i * Math.PI) / 3) * 26, Math.sin((i * Math.PI) / 3) * 26, 20, 14, fill, ` stroke-width="5" transform="rotate(${i * 60} ${Math.cos((i * Math.PI) / 3) * 26} ${Math.sin((i * Math.PI) / 3) * 26})"`);
  return g(`translate(${x} ${y}) scale(${s})`, line('M0 30 C-10 80 10 110 0 150', 9, '#3f8a2a'), leaf(-24, 90, 0.8, -50), petals, circle(0, 0, 18, C.yellow, ' stroke-width="5"'));
}

// A party popper: a striped cone with its open end up.
function popper(x, y, s = 1, rot = 30) {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    P('M-34 -60 L0 90 L34 -60 Z', C.purple), line('M-24 -20 L22 -36 M-16 14 L16 2 M-8 46 L8 40', 6, C.yellow),
    ellipse(0, -62, 36, 12, C.gold, ' stroke-width="5"'), line('M0 90 C10 110 -8 120 4 140', 5, C.red));
}

// Poker-style chips in a stack.
function chipStack(x, y, n = 3, fill = C.red, s = 1) {
  let out = '';
  for (let i = 0; i < n; i++) out += ellipse(0, -i * 14, 40, 14, fill, ' stroke-width="5"') + `<path d="M-30 ${-i * 14} h12 M18 ${-i * 14} h12" stroke="#fff" stroke-width="5"/>`;
  return g(`translate(${x} ${y}) scale(${s})`, shadow(0, 14, 44, 8), out);
}

// A "wanted" poster.
function poster(x, y, s = 1, rot = -4, inner = '', words = 'WANTED') {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    shadow(6, 120, 90, 10, 0.2),
    rect(-96, -116, 192, 232, 6, '#f3e2b8'),
    text(0, -78, words, '#7a4a22', 34, ' stroke-width="0"'), inner,
    circle(-80, -102, 6, C.red, ' stroke-width="3"'), circle(80, -102, 6, C.red, ' stroke-width="3"'));
}

// --- Scenes -----------------------------------------------------------------------------------------

// --- Sixth-wave motifs ------------------------------------------------------------------------------

function compassRose(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 96, 80, 14),
    circle(0, 0, 86, C.gold), circle(0, 0, 70, PAPER, ' stroke-width="5"'),
    P('M0 -62 L14 0 L0 62 L-14 0 Z', C.red), P('M0 -62 L14 0 L-14 0 Z', '#ffd0d6', ' stroke-width="4"'),
    P('M-62 0 L0 -12 L62 0 L0 12 Z', C.steel, ' stroke-width="4"'),
    circle(0, 0, 9, INK, ' stroke-width="2"'),
    text(0, -70, 'N', C.white, 26));
}

function hook(x, y, s = 1, rot = 0) {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    line('M0 -90 V20 C0 60 -50 60 -50 20', 16, INK), line('M0 -90 V20 C0 60 -50 60 -50 20', 8, C.steel),
    P('M-50 20 L-64 -4 L-36 6 Z', C.steel, ' stroke-width="4"'),
    circle(0, -96, 12, C.steel));
}

function rope(d) {
  return line(d, 12, INK) + line(d, 6, '#d8b27a') + `<path d="${d}" fill="none" stroke="#8a6a3c" stroke-width="2" stroke-dasharray="6 6"/>`;
}

function crosshair(x, y, r = 46, color = C.red) {
  return g(`translate(${x} ${y})`,
    circle(0, 0, r, 'none', ` stroke="${color}" stroke-width="8"`), circle(0, 0, r * 0.45, 'none', ` stroke="${color}" stroke-width="6"`),
    line(`M${-r - 16} 0 H${-r * 0.3} M${r * 0.3} 0 H${r + 16} M0 ${-r - 16} V${-r * 0.3} M0 ${r * 0.3} V${r + 16}`, 7, color));
}

function pit(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    ellipse(0, 0, 120, 40, '#6b8f3c'), ellipse(0, 2, 92, 28, '#2a1f33'),
    `<path d="M-80 4 C-40 30 40 30 80 4" fill="none" stroke="#4a3a2a" stroke-width="6"/>`,
    line('M-104 -6 l-10 -16 M100 -8 l12 -14 M-60 -30 l-4 -16', 5, '#4f7a2a'));
}

function moon(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`, P('M20 -50 C-30 -40 -40 30 10 50 C-50 60 -80 -10 -40 -44 C-20 -60 0 -58 20 -50Z', '#fff3b0'));
}

function zzz(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`, text(0, 0, 'Z', C.white, 48), text(36, -40, 'Z', C.white, 36), text(64, -74, 'z', C.white, 28));
}

function toyHorse(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 112, 110, 14),
    rect(-110, 70, 220, 22, 8, C.wood),
    circle(-80, 100, 18, C.steel), circle(80, 100, 18, C.steel),
    rect(-20, 30, 18, 46, 6, C.wood), rect(40, 30, 18, 46, 6, C.wood), rect(-70, 30, 18, 46, 6, C.wood),
    P('M-90 -10 C-90 -40 60 -40 70 -10 L74 36 H-94 Z', '#c48a52'),
    P('M40 -24 L70 -110 C90 -118 120 -100 116 -76 L86 -64 L80 -10 Z', '#c48a52'),
    P('M70 -110 C60 -120 56 -134 66 -140 C74 -126 84 -118 92 -116 Z', C.wood, ' stroke-width="4"'),
    circle(96, -88, 6, INK, ' stroke-width="2"'),
    line('M-70 -2 H40 M-70 18 H40', 5, '#9a6a43'),
    shine('M-80 -24 C-40 -34 20 -34 50 -26 C10 -24 -40 -20 -78 -14Z', 0.4));
}

function gate(x, y, s = 1, open = false) {
  const arm = open ? 'rotate(-55)' : 'rotate(0)';
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 70, 140, 12),
    rect(-150, -20, 40, 90, 8, C.dark), rect(-150, -40, 40, 22, 6, C.yellow),
    `<g transform="translate(-120 -10) ${arm}">${rect(0, -12, 280, 24, 10, PAPER)}${[40, 100, 160, 220].map((bx) => `<rect x="${bx}" y="-12" width="30" height="24" fill="${C.red}"/>`).join('')}${rect(0, -12, 280, 24, 10, 'none')}</g>`);
}

function pot(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 82, 100, 14),
    P('M-100 -20 C-100 70 -60 80 0 80 C60 80 100 70 100 -20 Z', C.dark),
    ellipse(0, -20, 104, 26, '#5a5280'), ellipse(0, -20, 84, 18, '#2a2540', ' stroke-width="4"'),
    rect(-120, -30, 24, 14, 6, C.steel), rect(96, -30, 24, 14, 6, C.steel),
    shine('M-80 0 C-78 30 -60 50 -40 58 C-66 40 -72 22 -74 0Z', 0.35));
}

function swords(x, y, s = 1) {
  const blade = (rot) => g(`rotate(${rot})`, P('M-6 -110 L6 -110 L8 30 L-8 30 Z', '#dfe7f5'), rect(-30, 30, 60, 12, 5, C.gold), rect(-7, 42, 14, 44, 5, C.wood), circle(0, 92, 10, C.gold));
  return g(`translate(${x} ${y}) scale(${s})`, blade(-35), blade(35));
}

function boomerang(x, y, s = 1, rot = 0) {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    P('M-100 40 C-60 -10 -10 -60 40 -70 C70 -76 90 -60 76 -44 C40 -30 -20 10 -60 60 C-80 80 -110 64 -100 40Z', C.orange),
    shine('M-80 40 C-50 0 -10 -40 30 -56 C0 -36 -40 0 -70 46Z', 0.45));
}

function chameleon(x, y, s = 1, fill = C.mint) {
  return g(`translate(${x} ${y}) scale(${s})`,
    shadow(0, 70, 110, 12),
    P('M-90 20 C-90 -40 40 -60 80 -20 C110 10 90 50 50 50 H-60 C-80 50 -90 40 -90 20Z', fill),
    P('M80 -20 C100 -30 120 -10 110 10 C104 20 92 18 90 8', fill, ' stroke-width="6"'),
    circle(50, -10, 16, PAPER, ' stroke-width="5"'), circle(54, -10, 7, INK, ' stroke-width="2"'),
    P('M-90 20 C-130 20 -140 60 -110 70 C-90 76 -84 56 -100 50', 'none', ' stroke-width="8"'),
    line('M-40 50 V76 M20 50 V76', 9, INK), line('M-40 50 V76 M20 50 V76', 4, fill),
    shine('M-70 -10 C-40 -40 20 -44 50 -36 C10 -30 -30 -20 -64 2Z', 0.35));
}

function envelope(x, y, s = 1, rot = 0, fill = PAPER) {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    rect(-80, -50, 160, 100, 10, fill), P('M-80 -50 L0 10 L80 -50', 'none', ' stroke-width="6"'),
    circle(0, 12, 14, C.red, ' stroke-width="4"'));
}

function heart(x, y, s = 1, fill = C.red) {
  return g(`translate(${x} ${y}) scale(${s})`,
    P('M0 60 C-80 10 -90 -50 -50 -64 C-24 -72 -6 -54 0 -40 C6 -54 24 -72 50 -64 C90 -50 80 10 0 60Z', fill),
    shine('M-60 -40 C-56 -58 -36 -62 -24 -54 C-40 -50 -50 -42 -54 -30Z', 0.5));
}

function mapSheet(x, y, s = 1, rot = 0) {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    shadow(8, 104, 140, 12, 0.2),
    P('M-150 -90 L-50 -110 L50 -90 L150 -110 V90 L50 110 L-50 90 L-150 110 Z', '#f3e6c4'),
    line('M-50 -110 V90 M50 -90 V110', 4, '#c9b88c'),
    `<path d="M-120 50 C-80 10 -20 40 20 -10 S100 -40 120 -70" fill="none" stroke="${C.red}" stroke-width="7" stroke-dasharray="14 10" stroke-linecap="round"/>`,
    text(120, -50, 'X', C.red, 40), circle(-120, 50, 10, C.blue, ' stroke-width="4"'));
}

function ladderHole(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    ellipse(0, 0, 110, 34, '#7a5a3a'), ellipse(0, 4, 86, 24, '#1e1628'),
    line('M-30 -110 V10 M30 -110 V10', 9, C.wood), line('M-30 -80 H30 M-30 -50 H30 M-30 -20 H30', 7, C.wood));
}

function planks(x, y, w = 300, s = 1) {
  let boards = '';
  for (let bx = -w / 2; bx < w / 2; bx += 40) boards += rect(bx, -26, 36, 52, 4, '#b58552', ' stroke-width="5"');
  return g(`translate(${x} ${y}) scale(${s})`, boards, line(`M${-w / 2 - 10} -30 H${w / 2 + 10} M${-w / 2 - 10} 30 H${w / 2 + 10}`, 8, '#7a5233'));
}

function eye(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    P('M-70 0 C-40 -44 40 -44 70 0 C40 44 -40 44 -70 0Z', PAPER),
    circle(0, 0, 26, C.blue, ' stroke-width="5"'), circle(0, 0, 11, INK, ' stroke-width="2"'), circle(-8, -8, 5, '#fff', ' stroke-width="0"'));
}

function iceTile(x, y, s = 1) {
  return g(`translate(${x} ${y}) scale(${s})`,
    poly([[-130, 30], [-80, -40], [130, -40], [80, 30]], '#cdeffd'),
    shine('M-90 18 L-60 -24 L-30 -24 L-60 18Z', 0.7), shine('M40 18 L70 -24 L90 -24 L60 18Z', 0.5));
}

function cardBack(x, y, s = 1, rot = 0, fill = C.purple) {
  return g(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
    shadow(4, 92, 46, 9, 0.2),
    rect(-50, -70, 100, 140, 14, fill),
    rect(-38, -58, 76, 116, 10, 'none', ' stroke="#ffffff" stroke-width="4" opacity="0.7"'),
    star(0, 0, 22, C.yellow, ' stroke-width="4"'));
}

const SCENES = {
  // Clock
  time_extension: ['clock', () => hourglass(230, 175, 1.05) + badgeText(370, 90, '+20s', C.mint, 40) + sparkles([[100, 80, 16], [400, 250, 12], [90, 250, 10, C.yellow]])],
  time_squeeze: ['clock', () => clockFace(240, 182, 92, { rim: C.red }) + g('translate(240 182)', P('M-190 -60 H-120 V60 H-190 Z', C.steel), P('M120 -60 H190 V60 H120 Z', C.steel), rect(-210, -14, 30, 28, 6, C.wood), rect(180, -14, 30, 28, 6, C.wood)) + speedLines(150, 140, 3, 34, 30, '#fff', 0.9) + badgeText(372, 78, '-15s', C.red, 38)],
  quick_step: ['clock', () => boot(170, 196, 1.15, C.mint) + speedLines(100, 140, 4, 60, 26) + clockFace(350, 128, 62, { rim: C.blue }) + g('translate(350 128)', rect(-20, -26, 14, 52, 5, INK, ' stroke-width="2"'), rect(6, -26, 14, 52, 5, INK, ' stroke-width="2"'))],
  blitz: ['clock', () => clockFace(170, 190, 86, { rim: C.gold }) + clockFace(330, 190, 86, { rim: C.blue }) + bolt(250, 150, 1.35) + sparkles([[250, 40, 18, C.white], [80, 80, 10], [410, 70, 12]])],
  time_steal: ['clock', () => g('translate(140 230)', P('M-60 70 C-70 10 -40 -50 10 -60 C50 -64 70 -30 60 10 C54 40 30 60 10 70 Z', '#6b4f9c'), text(0, 30, '$', C.gold, 54)) + stopwatch(300, 196, 78, C.gold) + g('translate(300 170)', rect(-62, -18, 124, 34, 16, INK, ' stroke-width="3"'), circle(-24, -2, 9, C.white, ' stroke-width="2"'), circle(24, -2, 9, C.white, ' stroke-width="2"')) + badgeText(400, 74, '+10s', C.mint, 32) + badgeText(110, 90, '-10s', C.red, 30)],

  // Intel
  spy_card: ['intel', () => g('translate(200 200)', shadow(0, 140, 90, 14), P('M-80 140 C-80 40 -60 0 0 0 C60 0 80 40 80 140 Z', '#4a3c6e'), P('M-30 6 L0 60 L30 6 Z', PAPER, ' stroke-width="5"'), circle(0, -36, 42, '#ffd7b5'), rect(-46, -54, 92, 22, 10, INK, ' stroke-width="3"'), circle(-17, -44, 8, C.white, ' stroke-width="2"'), circle(17, -44, 8, C.white, ' stroke-width="2"'), P('M-70 -66 Q0 -140 70 -66 Z', INK, ' stroke-width="3"'), rect(-86, -74, 172, 16, 8, INK, ' stroke-width="3"')) + card(350, 150, 1.05, 12, { art: C.pink, icon: star(0, -26, 20, C.yellow, ' stroke-width="4"') })],
  insight: ['intel', () => crystalBall(240, 180, 1.2) + sparkles([[120, 90, 16, C.yellow], [360, 80, 14], [380, 230, 10, C.pink]])],
  intel_leak: ['intel', () => folder(220, 220, 1.1, -6) + paper(330, 110, 1.1, 18) + paper(390, 170, 0.9, -12) + paper(130, 90, 0.85, -22) + `<path d="M150 296 q4 14 0 22 q-4 -8 0 -22z" fill="#9fd8ff" stroke="${INK}" stroke-width="3"/><path d="M250 300 q5 16 0 26 q-5 -10 0 -26z" fill="#9fd8ff" stroke="${INK}" stroke-width="3"/>`],
  sonar_ping: ['intel', () => sonarArcs(240, 230, 4) + chip(240, 290, 0.95, { face: 'q', enemy: true }) + text(380, 90, 'PING!', C.yellow, 52)],
  spy_alarm: ['intel', () => bell(240, 160, 1.15) + chip(120, 300, 0.7, { face: 'spy', enemy: true, rot: -8 }) + text(380, 280, '!!', C.red, 70) + sparkles([[100, 70, 14, C.yellow], [400, 70, 12]])],
  recon_drone: ['intel', () => drone(240, 90, 1.1) + chip(240, 315, 0.9, { enemy: true, face: 'flag' }) + sparkles([[90, 80, 12], [400, 60, 14, C.yellow]])],
  scout_report: ['intel', () => binoculars(200, 170, 1.4) + g('translate(360 210) rotate(8)', rect(-58, -80, 116, 160, 12, C.wood), rect(-46, -64, 92, 136, 6, PAPER, ' stroke-width="4"'), rect(-20, -90, 40, 20, 6, C.steel), line('M-30 -36 H30', 5, '#c9c4d9'), line('M-30 -14 H24', 5, '#c9c4d9'), star(-24, 20, 12, C.red, ' stroke-width="3"'), star(0, 20, 12, C.gold, ' stroke-width="3"'), star(24, 20, 12, C.mint, ' stroke-width="3"'))],
  radar_sweep: ['intel', () => radarScreen(240, 180, 120) + g('translate(380 270)', line('M0 0 L-24 -70', 7), P('M-70 -100 C-40 -60 0 -60 20 -100 Z', C.steel)) + sparkles([[80, 70, 14, C.yellow]])],
  code_breaker: ['intel', () => padlock(240, 190, 1.4) + g('translate(380 110) rotate(35)', circle(0, 0, 22, C.gold), rect(16, -6, 70, 12, 5, C.gold), rect(64, 4, 10, 16, 3, C.gold), rect(44, 4, 10, 12, 3, C.gold)) + sparkles([[90, 80, 14], [110, 270, 10, C.yellow]])],
  interrogation: ['intel', () => lamp(240, 70, 1.1) + chip(240, 320, 1, { enemy: true, face: 'q' }) + `<path d="M296 200 q12 18 0 30 q-12 -12 0 -30z" fill="#9fd8ff" stroke="${INK}" stroke-width="4"/>`],
  flag_hunter: ['intel', () => g('translate(220 200) rotate(-6)', rect(-150, -100, 300, 200, 14, '#f4dfae'), `<path d="M-120 60 C-60 -40 0 80 60 -10 C80 -40 100 -40 110 -60" fill="none" stroke="${C.red}" stroke-width="7" stroke-dasharray="14 12" stroke-linecap="round"/>`, line('M96 -78 L124 -50 M124 -78 L96 -50', 10, C.red), P('M-150 -60 C-120 -80 -80 -50 -60 -100', 'none', ' stroke="#c9a46a" stroke-width="5"')) + magnifier(370, 150, 0.9, -30)],

  // Tactics
  retreat: ['tactics', () => chip(300, 290, 1.05, { face: 'chevron' }) + arrow('M220 150 C120 150 110 250 150 290', C.yellow) + P('M150 312 L124 270 L176 276 Z', C.yellow) + smokePuff(380, 300, 0.6) + smokePuff(410, 260, 0.45)],
  swap: ['tactics', () => chip(150, 300, 0.95, { face: 'star' }) + chip(330, 300, 0.95, { face: 'chevron', base: C.mint }) + arrow('M160 140 C200 70 280 70 320 140', C.yellow) + P('M330 156 L300 124 L346 116 Z', C.yellow) + arrow('M320 330 C280 360 200 360 160 330', C.pink)],
  rally_cry: ['tactics', () => megaphone(200, 170, 1.2) + `<path d="M300 100 q40 70 0 140 M340 76 q56 94 0 188" fill="none" stroke="#fff" stroke-width="10" stroke-linecap="round" opacity="0.85"/>` + text(380, 120, '!', C.yellow, 80) + sparkles([[80, 70, 14, C.yellow], [420, 290, 12]])],
  haste: ['tactics', () => speedLines(200, 150, 5, 140, 30) + wings(300, 236, 0.85) + chip(300, 310, 1.05, { face: 'up' }) + arrow('M70 330 H170', C.yellow) + P('M188 330 L162 312 V348 Z', C.yellow) + sparkles([[420, 90, 14, C.yellow], [120, 80, 10]])],
  smoke_screen: ['tactics', () => chip(150, 300, 0.75, { enemy: false }) + chip(250, 300, 0.75, {}) + chip(350, 300, 0.75, {}) + cloud(160, 220, 1.05, '#ebe7ff', 0.95) + cloud(320, 210, 1.15, '#ddd7f6', 0.95) + cloud(250, 120, 0.9, '#f5f2ff', 0.9)],
  double_march: ['tactics', () => chip(170, 300, 0.95, { face: 'chevron' }) + chip(320, 260, 0.95, { face: 'chevron', base: C.mint }) + `<g fill="#ffffff" opacity="0.8">${[[90, 330], [110, 300], [240, 300], [260, 270], [390, 230], [410, 200]].map(([x, y]) => `<ellipse cx="${x}" cy="${y}" rx="11" ry="16"/>`).join('')}</g>` + text(250, 100, 'x2', C.yellow, 70)],
  teleport: ['tactics', () => portal(150, 300, 1) + portal(350, 140, 0.8) + chip(350, 150, 0.8, { face: 'star' }) + arrow('M170 250 C200 180 260 160 300 160', C.white) + sparkles([[240, 60, 14, C.yellow], [420, 280, 12, C.pink]])],

  // Traps
  jammer: ['trap', () => g('translate(180 200)', line('M0 120 L-50 260 M0 120 L50 260 M-30 200 H30', 8), rect(-10, -30, 20, 150, 6, C.steel), circle(0, -40, 18, C.red)) + `<path d="M120 120 q60 -60 120 0 M100 90 q80 -90 160 0" fill="none" stroke="#fff" stroke-width="9" stroke-linecap="round"/>` + g('translate(350 150)', P('M-80 -60 H80 V40 H0 L-30 70 V40 H-80 Z', PAPER), line('M-30 -30 L30 20 M30 -30 L-30 20', 14, C.red))],
  roadblock: ['trap', () => barricade(230, 200, 1.05) + cone(400, 250, 0.9) + cone(70, 260, 0.75)],
  freeze: ['trap', () => chip(240, 290, 1.05, { enemy: true, face: 'q' }) + ice(240, 290, 1.2) + snowflake(110, 90, 1.2) + snowflake(390, 70, 1) + snowflake(400, 230, 0.8) + sparkles([[80, 220, 12]])],
  quicksand: ['trap', () => swirl(240, 290, 1.25) + chip(240, 300, 0.9, { enemy: true, face: 'q', rot: 12, noShadow: true }) + swirl(240, 312, 1.1, C.sand, '#b98a3f').replace('ellipse', 'ellipse') + `<path d="M150 296 C170 330 310 330 330 296" fill="${C.sand}" stroke="${INK}" stroke-width="${SW}"/>` + text(380, 110, 'GLUG!', C.yellow, 40)],
  chaos_order: ['trap', () => dice(180, 200, 1.4, -18, 5) + dice(320, 170, 1.2, 22, 3) + `<path d="M120 90 C180 30 300 30 360 90" fill="none" stroke="#fff" stroke-width="9" stroke-linecap="round" opacity="0.85"/>` + text(250, 330, '?!', C.yellow, 64)],
  sabotage: ['trap', () => bomb(220, 210, 1.3) + g('translate(370 230) rotate(-30)', rect(-12, -10, 24, 110, 10, C.steel), P('M-36 -30 C-36 -70 36 -70 36 -30 L18 -30 L12 -50 H-12 L-18 -30Z', C.steel))],
  mine_field: ['trap', () => mine(240, 250, 1.3) + text(380, 110, 'BOOM?', C.yellow, 44) + sparkles([[100, 100, 12, C.yellow]])],
  counterspell: ['trap', () => `<circle cx="240" cy="190" r="140" fill="none" stroke="#fff" stroke-width="6" stroke-dasharray="18 12" opacity="0.8"/><circle cx="240" cy="190" r="112" fill="none" stroke="${C.yellow}" stroke-width="5" opacity="0.8"/>` + card(240, 190, 1.2, -8, { art: C.blue }) + line('M206 100 L236 170 L218 200 L262 280', 10, INK) + line('M206 100 L236 170 L218 200 L262 280', 4, C.white) + sparkles([[120, 80, 16, C.yellow], [380, 300, 14, C.pink], [370, 80, 12]])],

  // Support
  fortify: ['support', () => shield(240, 190, 1.25, C.blue) + arrow('M60 80 L150 140', C.red) + `<path d="M140 110 l30 30 l-34 6z" fill="${C.red}" stroke="${INK}" stroke-width="5"/>` + sparkles([[170, 140, 18, C.yellow], [380, 90, 12]])],
  trench: ['support', () => chip(240, 260, 1.05, { face: 'star' }) + helmet(240, 135, 0.8) + sandbag(150, 300, 1) + sandbag(240, 312, 1) + sandbag(330, 300, 1) + sandbag(195, 272, 0.9, -6) + sandbag(285, 272, 0.9, 6)],
  decoy: ['support', () => chip(240, 300, 1.05, { face: 'star', body: '#ffe9b0' }) + g('translate(240 180) rotate(-8)', P('M-70 -40 C-70 -80 70 -80 70 -40 C70 10 40 40 0 40 C-40 40 -70 10 -70 -40Z', PAPER), circle(-28, -30, 12, INK, ' stroke-width="2"'), circle(28, -30, 12, INK, ' stroke-width="2"'), line('M-26 6 C-10 20 10 20 26 6', 6), line('M70 -20 L120 40', 8, C.wood)) + text(390, 110, '?', C.purple, 70)],
  ceasefire: ['support', () => flagOnPole(230, 330, 1.25, PAPER, true) + g('translate(380 120)', P('M-40 10 C-20 -30 30 -30 40 0 C60 -4 70 6 60 14 C40 30 -20 34 -40 10Z', PAPER), circle(18, -6, 5, INK, ' stroke-width="1"'), P('M52 4 L72 0 L58 14Z', C.gold, ' stroke-width="3"'))],
  reinforcement: ['support', () => parachute(240, 110, 1, C.mint) + chip(240, 300, 0.85, { face: 'chevron' }) + badgeText(390, 260, '+1', C.mint, 44)],
  second_chance: ['support', () => wings(240, 230, 0.95) + chip(240, 300, 1, { face: 'star' }) + `<ellipse cx="240" cy="148" rx="46" ry="12" fill="none" stroke="${C.yellow}" stroke-width="10"/>` + P('M380 120 C380 96 412 92 420 112 C428 92 460 96 460 120 C460 150 420 170 420 176 C420 170 380 150 380 120Z', C.pink)],
  shuffle: ['support', () => cup(150, 240, 1, -6, C.red) + cup(330, 240, 1, 6, C.blue) + arrow('M170 110 C210 60 270 60 310 110', C.yellow) + arrow('M310 330 C270 360 210 360 170 330', C.yellow) + text(240, 300, '?', C.white, 60)],
  counter_intel: ['support', () => g('translate(240 250)', P('M-80 -10 H80 L66 90 H-66 Z', C.steel), line('M-60 10 H60 M-56 40 H56', 4, '#6c7894')) + folder(240, 200, 0.75, 8) + flame(200, 170, 0.9) + flame(270, 160, 1.1) + text(390, 100, 'POOF', C.yellow, 40)],
  promotion: ['support', () => chip(240, 300, 1.1, { face: 'chevron', badge: C.gold }) + arrow('M100 300 V150', C.mint) + P('M100 130 L74 168 H126 Z', C.mint) + star(380, 110, 34, C.yellow) + confetti([[120, 70, 20, C.pink], [330, 60, -30, C.blue], [410, 210, 40, C.mint], [80, 210, -10, C.yellow]])],
  recall: ['support', () => hand(140, 260, 1.3, 20) + card(340, 140, 0.95, 20, { art: C.mint }) + arrow('M300 230 C260 300 200 300 180 240', C.yellow) + P('M170 220 L160 260 L196 248 Z', C.yellow)],
  // Third wave ----------------------------------------------------------------------------------
  overclock: ['clock', () => rays(230, 190, 100, 170, 14, C.yellow, 0.35, 14) + clockFace(230, 190, 92, { rim: C.orange }) + bolt(230, 186, 0.75) + badgeText(390, 84, 'x2', C.mint, 54) + speedLines(120, 120, 3, 40, 30, '#fff', 0.9)],
  fresh_clock: ['clock', () => `<path d="M120 190 A120 120 0 1 1 168 286" fill="none" stroke="${INK}" stroke-width="22" stroke-linecap="round"/><path d="M120 190 A120 120 0 1 1 168 286" fill="none" stroke="${C.white}" stroke-width="10" stroke-linecap="round"/>` + P('M140 300 L196 300 L160 256 Z', C.white) + stopwatch(240, 196, 76, C.mint) + sparkles([[400, 80, 16, C.yellow], [80, 80, 12], [410, 290, 10]])],
  hurry_up: ['clock', () => speedLines(130, 170, 4, 70, 28) + boot(160, 220, 1.1, C.blue) + clockFace(330, 160, 74, { rim: C.red }) + badgeText(370, 300, '15s', C.red, 40) + text(330, 60, '!!', C.yellow, 54)],
  time_bank: ['clock', () => piggy(220, 230, 1.05) + coin(220, 92, 34, 'clock') + `<path d="M220 128 V150" stroke="#fff" stroke-width="6" stroke-dasharray="6 6" stroke-linecap="round"/>` + badgeText(392, 120, '+15s', C.mint, 34) + coin(380, 260, 22, 'star') + coin(410, 292, 18, 'blank')],
  last_second: ['clock', () => wings(240, 196, 0.95) + stopwatch(240, 200, 74, C.red) + badgeText(382, 72, '0:01', C.red, 34) + sparkles([[90, 80, 14, C.yellow], [410, 290, 12], [70, 280, 10]])],
  eagle_eye: ['intel', () => eagleHead(170, 190, 1.05) + chip(330, 330, 0.62, { enemy: true, face: 'star' }) + chip(420, 300, 0.55, { enemy: true, face: 'chevron' }) + `<path d="M220 150 L330 230 M220 150 L420 210" stroke="#fff6b3" stroke-width="6" stroke-dasharray="10 10" stroke-linecap="round" opacity="0.8"/>` + sparkles([[420, 70, 14, C.yellow]])],
  wiretap: ['intel', () => headphones(170, 150, 1.1) + `<path d="M120 220 C120 300 260 300 280 250" fill="none" stroke="${INK}" stroke-width="10"/><path d="M120 220 C120 300 260 300 280 250" fill="none" stroke="${C.steel}" stroke-width="4"/>` + chip(350, 320, 0.85, { enemy: true, face: 'q' }) + `<path d="M396 170 q20 24 0 48 M420 150 q34 44 0 88" fill="none" stroke="#9fe6ff" stroke-width="8" stroke-linecap="round"/>`],
  heat_map: ['intel', () => heatGrid(220, 186, 1) + thermometer(410, 210, 1) + sparkles([[80, 60, 12, C.yellow], [380, 60, 10]])],
  wargame: ['intel', () => chip(140, 310, 1, { face: 'star' }) + chip(340, 310, 1, { enemy: true, face: 'q' }) + text(240, 190, 'VS', C.yellow, 70) + `<path d="M150 120 C190 70 290 70 330 120" fill="none" stroke="#fff" stroke-width="7" stroke-dasharray="12 10" stroke-linecap="round"/>` + sparkles([[240, 60, 16, C.yellow], [70, 80, 10], [420, 80, 12, C.pink]])],
  flag_sense: ['intel', () => `<g fill="none" stroke="#9fe6ff" stroke-width="6" stroke-dasharray="14 12" stroke-linecap="round" opacity="0.85"><circle cx="330" cy="250" r="60"/><circle cx="330" cy="250" r="110"/><circle cx="330" cy="250" r="160"/></g>` + flagOnPole(316, 300, 0.85, C.red) + chip(100, 320, 0.7, { face: 'star' }) + badgeText(140, 76, '4 STEPS', C.pink, 28)],
  census: ['intel', () => g('translate(170 190) rotate(-6)', rect(-90, -120, 180, 240, 14, C.wood), rect(-74, -100, 148, 206, 6, PAPER, ' stroke-width="5"'), rect(-30, -132, 60, 26, 8, C.steel), line('M-50 -60 V-10 M-34 -60 V-10 M-18 -60 V-10 M-2 -60 V-10 M-58 -20 L8 -50', 6, C.blue), line('M24 -60 V-10 M40 -60 V-10', 6, C.blue), line('M-50 30 H50 M-50 56 H30', 6, '#c9c4d9')) + chip(340, 320, 0.6, { enemy: true, face: 'q' }) + chip(410, 300, 0.55, { enemy: true, face: 'q' }) + chip(370, 220, 0.5, { enemy: true, face: 'q' })],
  satellite_scan: ['intel', () => `<path d="M200 120 L80 330 H400 Z" fill="#fff6b3" opacity="0.35"/>` + g('translate(240 300)', ...[-1, 0, 1].flatMap((i) => [-1, 0, 1].map((j) => rect(i * 52 - 24, j * 18 - 8, 48, 16, 4, (i + j) % 2 ? '#3a6fd8' : '#5a8ef0', ' stroke-width="3"')))) + satellite(220, 96, 0.9) + sparkles([[420, 70, 14, C.yellow], [60, 70, 10]])],
  lie_detector: ['intel', () => polygraph(220, 190, 1.05) + chip(400, 320, 0.6, { enemy: true, face: 'q' }) + mask(400, 150, 1, C.purple) + text(110, 90, '?!', C.yellow, 48)],
  spy_catcher: ['intel', () => net(170, 150, 1.05) + chip(300, 320, 0.95, { enemy: true, face: 'spy', rot: 10 }) + text(400, 110, 'GOT YA', C.yellow, 36) + sparkles([[420, 260, 12, C.pink]])],
  debrief: ['intel', () => polaroid(220, 180, 1, -6, chip(0, 30, 0.62, { enemy: true, face: 'star', noShadow: true })) + g('translate(220 200) rotate(-14)', rect(-74, -24, 148, 40, 8, 'none', ` stroke="${C.red}" stroke-width="6"`), text(0, 8, 'IDENTIFIED', C.red, 22, ' stroke-width="0"')) + magnifier(390, 150, 0.8, -30)],
  flank: ['tactics', () => g('translate(240 230)', ...[0, 1, 2, 3].flatMap((i) => [0, 1, 2].map((j) => rect(-160 + i * 80, -110 + j * 80, 80, 80, 0, (i + j) % 2 ? '#7d5bd6' : '#9d82e8', ' stroke-width="3" opacity="0.85"')))) + chip(330, 220, 0.85, { face: 'chevron' }) + arrow('M180 300 L290 200', C.yellow) + P('M308 184 L270 192 L292 222 Z', C.yellow) + `<g fill="#ffffff" opacity="0.6">${[[150, 320], [200, 280]].map(([x, y]) => `<ellipse cx="${x}" cy="${y}" rx="10" ry="15" transform="rotate(45 ${x} ${y})"/>`).join('')}</g>`],
  charge: ['tactics', () => speedLines(190, 210, 5, 120, 26) + chip(300, 300, 1.05, { face: 'chevron' }) + arrow('M300 160 V60', C.yellow) + P('M300 36 L272 72 H328 Z', C.yellow) + smokePuff(170, 320, 0.7) + smokePuff(120, 300, 0.5)],
  leapfrog: ['tactics', () => chip(250, 320, 0.9, { face: 'star', base: C.mint }) + chip(380, 240, 0.85, { face: 'up' }) + `<path d="M110 300 C150 90 330 70 370 170" fill="none" stroke="${INK}" stroke-width="16" stroke-linecap="round" stroke-dasharray="2 26"/><path d="M110 300 C150 90 330 70 370 170" fill="none" stroke="${C.yellow}" stroke-width="8" stroke-linecap="round" stroke-dasharray="2 26"/>` + P('M372 196 L352 158 L392 162 Z', C.yellow) + sparkles([[240, 70, 16, C.yellow], [90, 90, 10]])],
  formation: ['tactics', () => [90, 190, 290, 390].map((x, i) => chip(x, 300 - (i % 2) * 6, 0.62, { face: 'chevron' }) + arrow(`M${x} 210 V160`, C.yellow) + P(`M${x} 138 L${x - 18} 166 H${x + 18} Z`, C.yellow)).join('') + text(240, 90, 'MARCH!', C.yellow, 52)],
  tornado: ['tactics', () => tornado(240, 200, 1.15) + chip(110, 200, 0.55, { enemy: true, face: 'q', rot: -30 }) + chip(380, 130, 0.5, { enemy: true, face: 'q', rot: 40 }) + `<path d="M140 130 C200 80 300 80 350 110" fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round" opacity="0.8"/>` + sparkles([[420, 300, 12]])],
  wildcard: ['tactics', () => card(160, 200, 1.05, -14, { art: C.pink, icon: text(0, -10, '?', C.yellow, 52) }) + card(320, 190, 1.15, 10, { art: C.mint, icon: star(0, -26, 22, C.yellow, ' stroke-width="4"') }) + sparkles([[240, 60, 18, C.yellow], [80, 80, 12, C.white], [420, 300, 14, C.pink], [410, 80, 10]])],
  coin_flip: ['tactics', () => g('translate(240 150) scale(1 0.55)', coin(0, 0, 70, 'star')) + `<path d="M150 230 q90 40 180 0" fill="none" stroke="#fff" stroke-width="7" stroke-dasharray="10 10" stroke-linecap="round" opacity="0.85"/>` + hand(240, 270, 1.05, 0) + coin(390, 100, 26, 'blank') + text(100, 100, '?', C.yellow, 60)],
  morale_boost: ['tactics', () => drum(220, 220, 1.05) + `<path d="M330 110 q30 40 0 80 M360 90 q44 60 0 120" fill="none" stroke="#fff" stroke-width="8" stroke-linecap="round" opacity="0.85"/>` + P('M400 150 C400 126 432 122 440 142 C448 122 480 126 480 150 C480 180 440 200 440 206 C440 200 400 180 400 150Z', C.pink) + sparkles([[80, 90, 14, C.yellow], [100, 300, 10]])],
  earthquake: ['tactics', () => crack(240, 270, 1.1) + g('translate(150 200) rotate(-24)', rect(-70, -16, 140, 30, 8, PAPER), `<path d="M-50 -16 l18 0 l-14 30 l-18 0z M10 -16 l18 0 l-14 30 l-18 0z" fill="${C.red}"/>`, rect(-70, -16, 140, 30, 8, 'none')) + g('translate(350 170) rotate(30)', mine(0, 0, 0.55)) + `<path d="M40 120 l20 -10 M430 130 l-20 -12 M60 180 l24 2 M420 210 l-24 0" stroke="#fff" stroke-width="7" stroke-linecap="round"/>` + text(240, 90, 'RUMBLE!', C.yellow, 48)],
  rewind: ['tactics', () => rewindIcon(170, 140, 1.15) + chip(360, 300, 0.85, { enemy: true, face: 'q' }) + `<path d="M360 210 C330 150 270 150 250 200" fill="none" stroke="#fff" stroke-width="7" stroke-dasharray="10 10" stroke-linecap="round"/>` + `<g fill="#ffffff" opacity="0.6">${[[300, 330], [250, 320]].map(([x, y]) => `<ellipse cx="${x}" cy="${y}" rx="10" ry="15"/>`).join('')}</g>` + sparkles([[420, 70, 14, C.yellow]])],
  booby_trap: ['trap', () => chip(170, 300, 1, { face: 'star' }) + `<path d="M210 260 C260 250 280 290 320 270" fill="none" stroke="${INK}" stroke-width="7"/>` + bomb(350, 230, 0.85) + text(240, 90, 'SURPRISE!', C.yellow, 40) + sparkles([[90, 100, 12, C.yellow]])],
  overwatch: ['trap', () => `<path d="M240 140 L420 330 H310 Z" fill="#fff6b3" opacity="0.4"/>` + watchtower(170, 180, 1) + chip(380, 320, 0.7, { enemy: true, face: 'q' }) + text(380, 210, '!', C.yellow, 60) + sparkles([[420, 70, 12]])],
  barbed_wire: ['trap', () => g('translate(240 200)', rect(-176, -60, 16, 140, 6, C.wood), rect(160, -60, 16, 140, 6, C.wood)) + barbedCoil(240, 190, 320, 1) + barbedCoil(240, 250, 320, 0.95) + sparkles([[100, 80, 12, C.white], [400, 70, 10, C.yellow]])],
  flood: ['trap', () => g('translate(240 0)', rect(-60, 0, 120, 360, 0, '#8fd0ff', ' stroke-width="0" opacity="0.35"')) + waves(240, 230, 480, 1) + chip(120, 250, 0.6, { enemy: true, face: 'q', rot: -12 }) + `<path d="M330 90 q8 18 0 30 q-8 -12 0 -30z M370 130 q6 14 0 22 q-6 -8 0 -22z" fill="#bfeaff" stroke="${INK}" stroke-width="4"/>` + text(240, 110, 'SPLASH!', C.white, 44)],
  tripwire: ['trap', () => tripPegs(240, 260, 1) + boot(280, 190, 1, C.red) + `<path d="M380 120 l14 -24 M404 140 l24 -12 M400 170 l26 2" stroke="#fff" stroke-width="7" stroke-linecap="round"/>` + text(120, 110, 'TWANG!', C.yellow, 40)],
  mine_cluster: ['trap', () => mine(150, 250, 0.95) + mine(330, 280, 0.9) + mine(260, 170, 0.6) + badgeText(390, 90, 'x2', C.red, 44) + sparkles([[90, 100, 12, C.yellow]])],
  mutiny: ['trap', () => chip(240, 310, 1.1, { face: 'star', body: '#e5dcff', base: C.blue, badge: C.pink }) + `<path d="M120 200 A130 110 0 0 1 360 200" fill="none" stroke="${INK}" stroke-width="16" stroke-linecap="round"/><path d="M120 200 A130 110 0 0 1 360 200" fill="none" stroke="${C.yellow}" stroke-width="8" stroke-linecap="round"/>` + P('M372 214 L344 186 L380 178 Z', C.yellow) + flagOnPole(400, 330, 0.55, C.blue) + flagOnPole(80, 330, 0.55, C.pink) + line('M60 240 L120 300 M120 240 L60 300', 10, C.red)],
  radio_silence: ['trap', () => radio(240, 210, 1.05) + noSign(240, 200, 120) + sparkles([[80, 70, 12, C.white], [410, 300, 12, C.yellow]])],
  decoy_flag: ['support', () => chip(220, 310, 1.05, { face: 'q', body: '#ffe9b0' }) + mask(220, 246, 0.8, INK) + flagOnPole(300, 270, 0.8, C.red) + text(400, 110, '?', C.purple, 70)],
  shell_game: ['support', () => cup(110, 250, 0.85, -4, C.red) + cup(240, 250, 0.85, 0, C.blue) + cup(370, 250, 0.85, 4, C.mint) + chip(240, 330, 0.32, { face: 'star', noShadow: true }) + arrow('M120 130 C170 80 220 80 240 120', C.yellow) + arrow('M370 130 C320 80 270 80 250 120', C.pink)],
  camouflage: ['support', () => chip(240, 310, 1.05, { face: 'star', body: '#9bc47a', base: '#5a8a3a', badge: '#3f6b2a' }) + leaf(170, 200, 1.4, -30) + leaf(310, 190, 1.3, 30, '#6fbf4a') + leaf(240, 170, 1.2, 0, '#4f9a33') + leaf(200, 260, 1, -60, '#7fcf5a') + leaf(290, 260, 1, 60) + sparkles([[420, 80, 12, C.white]])],
  bunker: ['support', () => bunkerDome(240, 250, 1) + chip(240, 200, 0.42, { face: 'star', noShadow: true }) + text(400, 100, 'SAFE', C.mint, 40) + arrow('M50 80 L140 140', C.red) + P('M158 152 L120 140 L138 118 Z', C.red) + sparkle(168, 160, 22, C.yellow) + arrow('M190 150 L230 100', C.white)],
  field_medic: ['support', () => medkit(170, 230, 1) + chip(350, 300, 0.85, { face: 'chevron' }) + `<path d="M350 180 q-20 -30 0 -46 q20 16 0 46z" fill="${C.pink}" stroke="${INK}" stroke-width="5"/>` + sparkles([[350, 110, 14, C.yellow], [420, 210, 10], [80, 90, 12]])],
  commission: ['support', () => chip(220, 310, 1.05, { face: 'chevron', badge: C.gold }) + medal(350, 210, 1.1) + arrow('M80 290 V160', C.mint) + P('M80 138 L54 176 H106 Z', C.mint) + confetti([[130, 70, 20, C.pink], [300, 60, -30, C.blue], [420, 330, 40, C.mint]])],
  supply_drop: ['support', () => parachute(240, 100, 0.95, C.blue) + crate(240, 250, 1) + card(400, 260, 0.6, 18, { art: C.mint }) + sparkles([[90, 90, 12, C.yellow], [80, 290, 10]])],
  // Fourth wave ----------------------------------------------------------------------------------
  time_loan: ['clock', () => clockFace(170, 190, 86, { rim: C.blue }) + g('translate(340 210) rotate(8)', rect(-70, -50, 140, 100, 8, PAPER), text(0, 12, 'IOU', C.red, 44, ' stroke-width="6"'), line('M-50 32 H50', 4, '#c9c4d9')) + badgeText(370, 84, '+30s', C.mint, 36) + coin(110, 300, 22, 'clock')],
  second_wind: ['clock', () => gust(220, 170, 1.05) + stopwatch(370, 230, 60, C.mint) + chip(110, 320, 0.6, { face: 'chevron' }) + badgeText(380, 74, '+30s', C.mint, 34)],
  hunch: ['intel', () => thought(250, 130, 1.05, star(0, -14, 34, C.yellow) + text(0, 50, '?', C.purple, 30, ' stroke-width="5"')) + chip(150, 320, 0.85, { enemy: true, face: 'q' })],
  sleeper_agent: ['intel', () => chip(200, 310, 1, { enemy: true, face: 'q' }) + text(300, 170, 'Z', C.white, 56) + text(350, 120, 'z', C.white, 40) + text(390, 84, 'z', C.white, 30) + hourglass(380, 260, 0.45) + badgeText(110, 90, '3 TURNS', C.purple, 26)],
  spy_network: ['intel', () => `<path d="M110 300 L240 200 L370 300 M110 300 L370 300" fill="none" stroke="#7fb6ff" stroke-width="6" stroke-dasharray="12 10" stroke-linecap="round"/>` + chip(110, 330, 0.6, { face: 'spy' }) + chip(370, 330, 0.6, { face: 'spy' }) + chip(240, 230, 0.6, { face: 'spy' }) + chip(240, 110, 0.5, { enemy: true, face: 'q' }) + sonarArcs(240, 160, 2, '#9fe6ff')],
  underdog: ['intel', () => chip(120, 320, 0.6, { face: 'star' }) + chip(270, 320, 1.05, { enemy: true, face: 'q' }) + chip(390, 300, 0.95, { enemy: true, face: 'q' }) + magnifier(150, 150, 0.85, -40) + text(120, 230, '!', C.yellow, 56)],
  static: ['intel', () => radio(220, 210, 1) + `<path d="M330 120 l20 -30 l14 40 l16 -46 l14 52 l18 -38 l12 24" fill="none" stroke="${C.yellow}" stroke-width="8" stroke-linejoin="round" stroke-linecap="round"/>` + `<g fill="#fff" opacity="0.8">${[[100, 80], [130, 110], [380, 260], [420, 300], [90, 300], [400, 90]].map(([x, y]) => `<rect x="${x}" y="${y}" width="8" height="8"/>`).join('')}</g>` + mask(380, 200, 0.9, C.purple)],
  flag_sprint: ['tactics', () => speedLines(230, 170, 5, 130, 28) + g('translate(300 330) rotate(12)', flagOnPole(0, 0, 1.05, C.red)) + smokePuff(150, 320, 0.7) + smokePuff(100, 300, 0.5) + text(400, 90, '!!', C.yellow, 56)],
  colonels_command: ['tactics', () => megaphone(160, 150, 0.9) + chip(170, 320, 0.75, { face: 'sun', badge: C.gold }) + chip(340, 300, 0.8, { face: 'chevron' }) + arrow('M340 190 V120', C.yellow) + P('M340 98 L316 130 H364 Z', C.yellow) + `<path d="M240 120 q24 30 0 60" fill="none" stroke="#fff" stroke-width="8" stroke-linecap="round"/>`],
  echo: ['tactics', () => `<g opacity="0.45">${card(300, 190, 1.1, 10, { art: C.mint })}</g>` + card(220, 190, 1.1, -6, { art: C.mint }) + `<path d="M340 110 q30 40 0 80 M370 90 q46 60 0 120 M400 70 q62 80 0 160" fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round" opacity="0.8"/>` + sparkles([[100, 80, 14, C.yellow]])],
  last_stand: ['tactics', () => g('translate(240 0)', rect(-200, 250, 400, 30, 0, '#8a6a4a', ' stroke-width="5"')) + chip(240, 300, 1.05, { face: 'star' }) + shield(330, 200, 0.6, C.red) + `<g fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round" opacity="0.8"><path d="M100 120 l40 30 M80 180 l50 10 M380 90 l-30 40"/></g>` + text(130, 90, '!', C.yellow, 64)],
  switcheroo: ['tactics', () => chip(140, 300, 0.95, { face: 'star' }) + chip(340, 300, 0.95, { enemy: true, face: 'q' }) + arrow('M160 140 C200 70 280 70 320 140', C.yellow) + P('M330 156 L300 124 L346 116 Z', C.yellow) + arrow('M320 330 C280 352 200 352 160 330', C.pink) + P('M150 316 L150 352 L182 340 Z', C.pink) + text(240, 230, '?!', C.white, 46)],
  rapid_fire: ['tactics', () => card(160, 200, 0.85, -18, { art: C.pink }) + card(240, 190, 0.85, 0, { art: C.blue }) + card(320, 200, 0.85, 18, { art: C.mint }) + bolt(400, 110, 0.7) + speedLines(120, 90, 3, 60, 22) + badgeText(110, 300, '+2', C.mint, 40)],
  copycat: ['tactics', () => mirror(320, 180, 1) + card(150, 200, 1.05, -8, { art: C.pink }) + `<g transform="translate(320 180) scale(-0.55 0.55)" opacity="0.75">${card(0, 0, 1, -8, { art: C.pink })}</g>` + sparkles([[420, 80, 12, C.yellow], [80, 80, 10]])],
  gambit: ['tactics', () => chip(230, 330, 0.8, { face: 'chevron' }) + `<g opacity="0.6">${wings(230, 250, 0.6)}</g>` + chip(110, 220, 0.6, { enemy: true, face: 'star' }) + chip(360, 220, 0.6, { enemy: true, face: 'sun' }) + `<path d="M150 140 L200 230 M330 140 L270 230" stroke="#fff6b3" stroke-width="6" stroke-dasharray="10 8" stroke-linecap="round"/>` + text(240, 90, 'GAMBIT', C.yellow, 40)],
  card_swap: ['tactics', () => card(140, 170, 0.95, -10, { art: C.pink }) + card(340, 170, 0.95, 10, { art: C.blue }) + arrow('M190 280 C220 320 260 320 290 280', C.yellow) + P('M300 262 L278 294 L310 300 Z', C.yellow) + arrow('M290 80 C260 40 220 40 190 80', C.pink) + P('M180 98 L202 66 L170 60 Z', C.pink)],
  spring_trap: ['trap', () => springCoil(240, 300, 1.05) + chip(260, 110, 0.75, { enemy: true, face: 'q', rot: 30 }) + `<path d="M200 190 l-20 -20 M300 180 l20 -24" stroke="#fff" stroke-width="7" stroke-linecap="round"/>` + text(120, 110, 'BOING!', C.yellow, 40)],
  red_tape: ['trap', () => card(240, 190, 1.2, -6, { art: C.blue }) + tape(110, 120, 380, 260, 'RED TAPE') + tape(120, 270, 370, 110) + badgeText(390, 300, '1 / TURN', C.red, 24)],
  bluff: ['trap', () => card(220, 190, 1.2, -8, { art: C.purple, icon: text(0, -10, '?', C.yellow, 52) }) + mask(240, 120, 1.1, INK) + text(390, 110, '?!', C.yellow, 54) + sparkles([[90, 300, 12, C.white]])],
  blizzard: ['trap', () => cloud(240, 110, 1.3, '#eef6ff') + snowflake(130, 220, 1.2) + snowflake(250, 250, 1.4) + snowflake(370, 210, 1.1) + chip(160, 330, 0.5, { enemy: true, face: 'q' }) + chip(320, 330, 0.5, { enemy: true, face: 'q' }) + ice(320, 330, 0.55) + ice(160, 330, 0.55)],
  vengeance: ['trap', () => chip(160, 320, 0.85, { enemy: true, face: 'q' }) + ice(160, 320, 0.95) + bolt(300, 170, 1.1, C.yellow) + flame(380, 280, 0.8) + text(330, 80, 'PAYBACK', C.yellow, 34)],
  pickpocket: ['trap', () => g('translate(330 230)', P('M-70 -60 H70 V60 C70 90 -70 90 -70 60 Z', '#6b4f9c'), line('M-60 -40 H60', 5, '#4a3670')) + card(320, 140, 0.8, 18, { art: C.gold }) + hand(160, 210, 1.2, 50) + sparkles([[240, 70, 14, C.yellow], [90, 300, 10]])],
  generals_presence: ['support', () => `<circle cx="240" cy="250" r="150" fill="#fff6b3" opacity="0.35"/>` + chip(240, 300, 1.05, { face: 'star', badge: C.gold }) + chip(110, 320, 0.65, { face: 'chevron' }) + chip(370, 320, 0.65, { face: 'chevron' }) + star(240, 90, 30, C.yellow) + sparkles([[120, 150, 12, C.white], [360, 140, 12, C.white]])],
  shield_wall: ['support', () => [100, 190, 280, 370].map((x) => shield(x, 230, 0.5, x % 180 === 100 ? C.blue : C.mint)).join('') + arrow('M240 60 V120', C.red) + line('M220 120 L260 150 M260 120 L220 150', 8, C.white)],
  hold_the_line: ['support', () => g('translate(240 0)', rect(-220, 240, 440, 22, 6, C.red, ' stroke-width="5"')) + barricade(240, 200, 0.85) + flagOnPole(420, 330, 0.55, C.blue) + text(240, 70, 'HOLD!', C.yellow, 54)],
  high_ground: ['support', () => hill(240, 300, 1) + chip(240, 270, 0.8, { face: 'star' }) + flagOnPole(320, 270, 0.6, C.gold) + sparkles([[100, 90, 14, C.yellow], [400, 80, 12]]) + rays(240, 200, 60, 140, 10, '#fff', 0.25, 10)],
  cleanse: ['support', () => chip(240, 310, 1, { face: 'star' }) + bubble(130, 160, 40) + bubble(200, 100, 26) + bubble(340, 150, 46) + bubble(400, 260, 24) + sparkles([[260, 200, 18, C.white], [120, 280, 12, C.white]])],
  demolition: ['support', () => dynamite(170, 250, 1.05, -10) + g('translate(340 230) rotate(20)', barricade(0, 0, 0.55)) + `<path d="M260 160 l20 -20 M300 200 l26 -6 M280 260 l24 14" stroke="#fff" stroke-width="7" stroke-linecap="round"/>` + text(360, 100, 'KA-BOOM', C.yellow, 36)],
  minesweeper: ['support', () => mine(300, 290, 0.8) + detector(170, 260, 1, -20) + `<path d="M260 210 q20 -20 40 0 M246 186 q34 -34 68 0" fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round"/>` + text(380, 110, 'BEEP', C.yellow, 40)],
  mulligan: ['support', () => card(170, 200, 0.95, -14, { art: C.pink }) + card(240, 190, 0.95, 0, { art: C.blue }) + card(310, 200, 0.95, 14, { art: C.mint }) + arrow('M110 320 C200 360 300 360 380 320', C.yellow) + P('M392 306 L362 312 L384 340 Z', C.yellow) + text(240, 70, 'REDRAW', C.yellow, 40)],
  rally_the_fallen: ['support', () => flagOnPole(240, 300, 1.05, C.blue) + chip(110, 330, 0.65, { face: 'chevron' }) + chip(370, 330, 0.65, { face: 'chevron' }) + arrow('M110 240 V176', C.mint) + P('M110 152 L88 184 H132 Z', C.mint) + arrow('M370 240 V176', C.mint) + P('M370 152 L348 184 H392 Z', C.mint) + badgeText(400, 90, '+2', C.mint, 40)],
  dispel: ['support', () => `<circle cx="240" cy="190" r="130" fill="none" stroke="#fff" stroke-width="6" stroke-dasharray="18 12" opacity="0.8"/>` + card(240, 190, 1.15, -6, { art: C.blue }) + line('M120 80 L360 300', 18, INK) + line('M120 80 L360 300', 9, C.pink) + sparkles([[110, 300, 14, C.yellow], [380, 80, 14, C.white], [400, 260, 10]])],
  // Fifth wave -----------------------------------------------------------------------------------
  clock_roulette: ['clock', () => wheel(220, 175, 112, [C.mint, C.red, C.mint, C.red, C.mint, C.red, C.mint, C.red]) + badgeText(390, 84, '+30s', C.mint, 34) + badgeText(394, 290, '-15s', C.red, 30) + sparkles([[80, 70, 14, C.yellow]])],
  sudden_death: ['clock', () => stopwatch(240, 200, 98, C.red) + flame(110, 270, 0.75) + flame(372, 270, 0.75) + badgeText(240, 60, '15s', C.red, 40) + bolt(380, 120, 0.5)],
  momentum: ['clock', () => speedLines(180, 170, 5, 110, 28) + chip(250, 300, 1, { face: 'chevron' }) + coin(380, 110, 30, 'clock') + coin(330, 70, 22, 'clock') + badgeText(390, 230, '+15s', C.mint, 32) + chip(90, 290, 0.5, { enemy: true, face: 'q', rot: -70, noShadow: true })],
  mirror_clock: ['clock', () => mirror(320, 180, 1) + clockFace(140, 190, 78, { rim: C.blue }) + `<g transform="translate(320 180) scale(-0.55 0.55)" opacity="0.8">${clockFace(0, 0, 78, { rim: C.blue, noShadow: true })}</g>` + sparkles([[420, 80, 12, C.white]])],
  tariff: ['clock', () => card(170, 190, 1.05, -8, { art: C.blue }) + coin(330, 150, 44, 'clock') + coin(380, 230, 30, 'clock') + badgeText(330, 300, '-10s', C.red, 34) + arrow('M240 130 C270 100 300 110 316 130', C.yellow)],
  gauge: ['intel', () => ruler(150, 190, 250) + chip(280, 310, 1.05, { enemy: true, face: 'q' }) + line('M180 150 H360', 8, C.yellow) + text(400, 140, 'CPT', C.yellow, 36) + arrow('M410 190 V240', C.mint) + P('M410 262 L392 234 H428 Z', C.mint)],
  hot_or_cold: ['intel', () => thermometer(120, 190, 1.2) + flame(250, 200, 0.85) + snowflake(370, 190, 2.2) + `<path d="M120 60 q40 -20 80 0" fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round" opacity="0.7"/>` + text(250, 70, 'HOT?', C.red, 40) + text(380, 300, 'COLD?', C.sky, 30)],
  informant: ['intel', () => folder(170, 210, 0.85, -8, 'FOR SALE') + hand(330, 270, 1.05, -40) + coin(300, 160, 26) + coin(350, 130, 22) + mask(110, 90, 0.8, INK) + text(400, 80, '$', C.gold, 54)],
  searchlight: ['intel', () => searchlight(110, 270, 1) + chip(330, 200, 0.75, { enemy: true, face: 'chevron' }) + chip(410, 130, 0.6, { enemy: true, face: 'q' }) + line('M40 330 H460', 6, '#7fb6ff')],
  sentry_report: ['intel', () => watchtower(150, 180, 0.95) + flagOnPole(380, 330, 0.65, C.blue) + chip(300, 330, 0.5, { enemy: true, face: 'q' }) + binoculars(250, 90, 0.5) + text(400, 90, '2!', C.yellow, 48)],
  counter_surveillance: ['intel', () => chip(170, 320, 1, { face: 'star' }) + `<g transform="translate(330 150)">${ellipse(0, 0, 90, 54, PAPER)}${circle(0, 0, 36, C.blue, ' stroke-width="5"')}${circle(0, 0, 16, INK, ' stroke-width="2"')}${circle(-8, -8, 6, '#fff', ' stroke-width="0"')}</g>` + `<path d="M250 210 L200 250" stroke="#fff6b3" stroke-width="8" stroke-dasharray="10 8" stroke-linecap="round"/>` + text(100, 100, '?!', C.yellow, 50)],
  lantern: ['intel', () => lantern(170, 200, 1.05) + chip(330, 310, 0.75, { enemy: true, face: 'chevron' }) + chip(420, 260, 0.55, { enemy: true, face: 'star' }) + chip(90, 330, 0.5, { face: 'chevron', badge: C.mint })],
  call_the_bluff: ['intel', () => card(260, 190, 1.15, 8, { art: C.purple, icon: text(0, -10, '?', C.yellow, 52) }) + g('translate(260 120) rotate(-8)', mask(0, 0, 1.1, INK)) + line('M190 70 L330 210', 10, C.red) + hand(110, 260, 1, 60) + badgeText(380, 300, 'CALLED!', C.red, 30)],
  clear_signal: ['intel', () => radio(200, 220, 1) + `<path d="M320 160 q30 -40 60 0 t60 0" fill="none" stroke="${C.mint}" stroke-width="9" stroke-linecap="round"/>` + `<path d="M320 200 q30 -40 60 0 t60 0" fill="none" stroke="${C.mint}" stroke-width="9" stroke-linecap="round" opacity="0.6"/>` + sparkles([[400, 80, 16, C.white], [110, 90, 12, C.yellow]]) + mask(390, 280, 0.6, '#6b7590') + line('M350 250 L430 310', 8, C.red)],
  double_agent: ['intel', () => g('translate(240 180)', P('M0 -110 C70 -110 100 -50 100 0 C100 70 50 110 0 110 Z', '#ffd7b5'), P('M0 -110 C-70 -110 -100 -50 -100 0 C-100 70 -50 110 0 110 Z', '#8b7cc9'), line('M0 -110 V110', 6), circle(40, -14, 12, INK, ' stroke-width="2"'), circle(-40, -14, 12, '#fff', ' stroke-width="4"'), line('M20 50 Q40 60 60 44', 6), line('M-60 44 Q-40 30 -20 50', 6)) + folder(400, 300, 0.45, 8)],
  graveyard_shift: ['intel', () => `<circle cx="390" cy="80" r="40" fill="#fff6b3" stroke="${INK}" stroke-width="6"/>` + grave(110, 270, 0.9, 'G4') + grave(240, 280, 1, '?') + grave(370, 270, 0.85, 'CPT') + lantern(250, 130, 0.45) + line('M20 340 H460', 6, '#7fb6ff')],
  line_up: ['intel', () => chip(140, 300, 1, { enemy: true, face: 'q' }) + chip(340, 300, 1, { enemy: true, face: 'q' }) + text(240, 230, 'VS', C.yellow, 64) + arrow('M190 130 L290 130', C.pink) + P('M310 130 L284 112 V148 Z', C.pink) + text(240, 90, '?', C.white, 44)],
  roll_call: ['intel', () => clipboard(180, 190, 1, -6) + chip(350, 320, 0.6, { enemy: true, face: 'star' }) + chip(420, 290, 0.5, { enemy: true, face: 'chevron' }) + chip(310, 230, 0.45, { enemy: true, face: 'spy' }) + text(390, 110, '#', C.yellow, 54)],
  card_counter: ['intel', () => card(150, 200, 0.85, -14, { art: '#7ff0cc' }) + card(220, 190, 0.85, -4, { art: '#7fb6ff' }) + card(290, 190, 0.85, 6, { art: C.pink }) + badgeText(150, 80, '2', C.mint, 36) + badgeText(240, 70, '1', C.blue, 36) + badgeText(330, 80, '3', C.red, 36) + magnifier(400, 260, 0.6, -40)],
  high_stakes: ['intel', () => chipStack(110, 300, 4, C.red) + chipStack(380, 300, 4, C.blue) + chip(170, 230, 0.75, { face: 'star', badge: C.gold }) + chip(320, 230, 0.75, { enemy: true, face: 'star', badge: C.gold }) + text(245, 90, 'ALL IN', C.yellow, 44) + sparkles([[245, 160, 16, C.white]])],
  showdown: ['intel', () => `<circle cx="240" cy="300" r="110" fill="#ffcf3f" opacity="0.75"/>` + line('M0 300 H480', 8, '#7fb6ff') + chip(120, 300, 0.9, { face: 'star' }) + chip(360, 300, 0.9, { enemy: true, face: 'q' }) + text(240, 110, 'SHOWDOWN', C.yellow, 40) + `<path d="M200 220 h80" stroke="#fff" stroke-width="6" stroke-dasharray="8 10" stroke-linecap="round"/>`],
  quick_draw: ['tactics', () => card(250, 180, 1.1, 18, { art: C.gold, icon: bolt(0, -26, 0.32) }) + speedLines(170, 120, 5, 90, 26) + g('translate(120 270)', P('M-40 -40 H40 V40 C40 80 -40 80 -40 40 Z', C.brown), line('M-30 -20 H30', 5, '#5a3a22')) + sparkles([[400, 90, 16, C.yellow], [390, 290, 10]])],
  party_popper: ['tactics', () => popper(150, 250, 1.25, 38) + confetti([[200, 120, 20, C.yellow], [240, 90, -30, C.pink], [280, 150, 50, C.mint], [320, 100, 10, C.blue], [360, 170, -40, C.yellow], [250, 200, 70, C.red], [400, 120, 30, C.mint], [300, 60, -10, C.pink], [220, 60, 40, C.blue], [350, 230, -20, C.pink], [420, 200, 60, C.yellow], [270, 250, 15, C.mint]]) + sparkles([[230, 160, 16, C.yellow], [380, 60, 12, C.white]]) + text(330, 290, 'POP!', C.yellow, 54)],
  lucky_coin: ['tactics', () => coin(240, 160, 72) + `<path d="M180 260 q60 50 120 0" fill="none" stroke="#fff" stroke-width="7" stroke-dasharray="10 10" stroke-linecap="round"/>` + chip(110, 320, 0.6, { face: 'star' }) + chip(370, 320, 0.6, { enemy: true, face: 'q' }) + sparkles([[140, 80, 14, C.white], [350, 70, 16, C.yellow]])],
  lucky_wheel: ['tactics', () => wheel(230, 175, 118, [C.mint, C.pink, C.yellow, C.blue, C.red, C.purple]) + sparkles([[420, 80, 16, C.yellow], [70, 90, 12, C.white], [410, 280, 12, C.white]])],
  second_front: ['tactics', () => parachute(250, 110, 0.9, C.red) + chip(250, 250, 0.7, { face: 'star', noShadow: true }) + chip(110, 330, 0.55, { enemy: true, face: 'q' }) + chip(390, 330, 0.55, { enemy: true, face: 'q' }) + `<path d="M40 300 H440" stroke="#fff" stroke-width="5" stroke-dasharray="14 10" opacity="0.7"/>`],
  human_wave: ['tactics', () => [80, 180, 280, 380].map((x, i) => chip(x + 20, 320 - (i % 2) * 16, 0.62, { face: 'chevron' })).join('') + [80, 180, 280, 380].map((x) => arrow(`M${x + 20} 200 V140`, C.yellow) + P(`M${x + 20} 118 L${x} 148 H${x + 40} Z`, C.yellow)).join('') + text(240, 70, 'CHARGE!', C.yellow, 40)],
  drill_sergeant: ['tactics', () => chip(150, 320, 0.95, { face: 'chevron', badge: C.red }) + megaphone(150, 140, 0.75) + chip(330, 310, 0.65, { enemy: true, face: 'q' }) + chip(420, 290, 0.55, { enemy: true, face: 'q' }) + text(300, 150, 'HALT!', C.yellow, 48) + `<path d="M240 120 q24 30 0 60" fill="none" stroke="#fff" stroke-width="8" stroke-linecap="round"/>`],
  bounty: ['tactics', () => poster(200, 180, 1, -4, chip(0, 50, 0.7, { enemy: true, face: 'q', noShadow: true })) + coin(360, 260, 36) + coin(410, 200, 26) + coin(380, 130, 20) + card(400, 300, 0.5, 18, { art: C.mint })],
  padlock: ['trap', () => card(240, 190, 1.2, -6, { art: C.pink }) + padlock(240, 210, 0.95, false) + `<path d="M110 300 L370 80" stroke="${C.steel}" stroke-width="14" stroke-linecap="round"/>` + text(380, 300, '3', C.yellow, 54)],
  embargo: ['trap', () => crate(170, 230, 1.1) + crate(300, 250, 0.9) + tape(80, 150, 400, 150, 'EMBARGO') + noSign(380, 110, 44)],
  purge: ['trap', () => broom(160, 200, 1.1, 30) + sparkles([[300, 150, 22, C.yellow], [360, 210, 16, C.white], [400, 120, 12, C.mint], [330, 280, 14, C.yellow]]) + clockFace(380, 280, 44, { rim: C.mint, noShadow: true }) + line('M340 250 L420 310', 10, C.red) + text(330, 80, 'PURGE', C.yellow, 40)],
  keep_out_sign: ['trap', () => signPost(240, 210, ['KEEP', 'OUT'], 1) + text(400, 120, '?', C.white, 56) + `<g opacity="0.35">${mine(240, 318, 0.4)}</g>`],
  demotion: ['trap', () => chip(230, 300, 1.1, { enemy: true, face: 'star' }) + arrow('M370 110 V230', C.red) + P('M370 256 L346 222 H394 Z', C.red) + g('translate(120 150) scale(1.5)', line('M-26 0 L0 -26 L26 0', 12, INK), line('M-26 0 L0 -26 L26 0', 6, C.yellow), line('M-26 24 L0 -2 L26 24', 12, INK), line('M-26 24 L0 -2 L26 24', 6, C.yellow)) + line('M76 96 L164 196', 12, C.red)],
  last_gasp: ['trap', () => chip(130, 320, 0.95, { face: 'star' }) + `<path d="M180 230 C240 200 300 220 360 200" fill="none" stroke="#dff7ff" stroke-width="22" stroke-linecap="round" opacity="0.8"/>` + chip(380, 310, 0.75, { enemy: true, face: 'q' }) + ice(380, 310, 0.75) + snowflake(270, 150, 1.6) + text(130, 110, '!!', C.yellow, 52)],
  war_bonds: ['support', () => g('translate(220 190) rotate(-6)', rect(-150, -90, 300, 180, 10, '#e7f5d6'), rect(-134, -74, 268, 148, 6, 'none', ` stroke="${C.green}" stroke-width="5"`), text(0, -20, 'BONDS', C.green, 46, ' stroke-width="0"'), star(0, 40, 26, C.gold)) + coin(390, 270, 36) + coin(400, 90, 26) + card(90, 300, 0.5, -16, { art: C.mint })],
  late_bloomer: ['support', () => flower(240, 140, 1.1) + card(240, 300, 0.7, 0, { art: '#e7f5d6' }) + sparkles([[120, 90, 14, C.yellow], [360, 100, 12, C.white], [380, 240, 10]])],
  lockbox: ['support', () => strongbox(240, 220, 1.1) + card(170, 130, 0.6, -14, { art: C.pink }) + card(300, 120, 0.6, 12, { art: C.blue }) + line('M210 150 L240 180 M290 140 L260 180', 6, '#fff')],
  insurance: ['support', () => umbrella(240, 150, 1.05, C.blue) + card(240, 270, 0.8, -4, { art: C.mint }) + `<path d="M100 60 l20 30 M150 40 l14 30 M340 50 l16 30 M390 70 l18 28" stroke="${C.purple}" stroke-width="8" stroke-linecap="round"/>`],
  care_package: ['support', () => parachute(240, 90, 0.85, C.mint) + giftBox(240, 220, 1) + chip(90, 330, 0.55, { face: 'star' }) + chip(390, 330, 0.55, { enemy: true, face: 'q' }) + sparkles([[160, 300, 12, C.yellow], [320, 300, 12, C.white]])],
  lend_lease: ['support', () => hand(150, 230, 1, 30) + card(220, 150, 0.75, 12, { art: C.pink }) + arrow('M280 120 C330 90 370 110 390 150', C.yellow) + card(370, 250, 0.65, -10, { art: C.blue }) + card(420, 230, 0.65, 10, { art: C.mint }) + badgeText(120, 80, '1 = 2', C.mint, 28)],
  salvage: ['support', () => magnet(150, 160, 1, 20) + card(300, 180, 0.8, 16, { art: C.purple }) + g('translate(330 320)', P('M-130 30 C-110 -10 -60 -20 -30 -6 C0 -30 60 -26 90 -4 C120 -10 140 10 130 30 Z', '#9a8f7a')) + `<path d="M200 140 q30 10 50 30 M210 190 q30 0 50 10" fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round"/>`],
  bug_sweep: ['support', () => magnifier(190, 170, 1.1, -30) + listeningBug(190, 170, 0.9) + broom(360, 230, 0.8, -30) + listeningBug(300, 320, 0.5) + noSign(300, 320, 40)],
  mine_boots: ['support', () => mine(260, 310, 0.85) + boot(250, 200, 1.05, C.mint) + springCoil(240, 300, 0.45) + text(390, 110, 'SAFE', C.yellow, 40) + sparkles([[120, 90, 14, C.white]])],
  firewall: ['support', () => bricks(240, 250, 380, 120) + flame(140, 160, 0.6) + flame(240, 150, 0.75) + flame(340, 160, 0.6) + card(90, 90, 0.5, -18, { art: C.pink }) + line('M70 60 L120 120', 8, C.red)],
  valor: ['support', () => medal(240, 210, 1.15) + chip(110, 320, 0.6, { face: 'chevron' }) + arrow('M370 270 V170', C.mint) + P('M370 146 L346 180 H394 Z', C.mint) + sparkles([[130, 90, 14, C.yellow], [380, 80, 12, C.white]])],
  chain_of_command: ['support', () => chip(110, 300, 0.85, { face: 'star', badge: C.gold }) + chip(370, 300, 0.85, { face: 'star', badge: C.blue }) + chainLinks(240, 200, 4, 0.9) + star(240, 90, 30, C.yellow) + arrow('M300 120 C340 140 360 170 366 200', C.yellow)],
  prisoner_exchange: ['support', () => g('translate(240 290)', rect(-200, -10, 400, 24, 6, C.wood), line('M-180 -10 V-60 M180 -10 V-60 M-180 -60 H180', 6, C.wood)) + chip(150, 280, 0.65, { face: 'star' }) + chip(330, 280, 0.65, { enemy: true, face: 'q' }) + arrow('M170 140 C220 100 260 100 310 140', C.mint) + P('M326 152 L298 134 L326 120 Z', C.mint) + arrow('M310 200 C260 230 220 230 170 200', C.pink) + P('M154 190 L182 208 L154 222 Z', C.pink)],
  deep_cover: ['support', () => chip(240, 310, 1.1, { face: 'spy' }) + helmet(240, 190, 1.05) + g('translate(240 254)', P('M-30 0 C-20 -12 -6 -8 0 0 C6 -8 20 -12 30 0 C20 8 -20 8 -30 0Z', C.brown, ' stroke-width="4"')) + text(380, 110, 'PVT?', C.yellow, 40)],
  royal_guard: ['support', () => chip(170, 310, 1.05, { face: 'star', badge: C.gold }) + g('translate(170 150)', P('M-40 20 L-50 -30 L-20 -6 L0 -44 L20 -6 L50 -30 L40 20 Z', C.gold)) + shield(340, 230, 0.75, C.red) + chip(420, 160, 0.45, { enemy: true, face: 'spy', rot: 40, noShadow: true }) + text(400, 300, 'NO!', C.yellow, 40)],
  // Sixth wave
  overtime: ['clock', () => stopwatch(200, 190, 100, C.mint) + card(380, 250, 0.55, 14, { art: C.mint }) + card(400, 150, 0.5, -10, { art: C.pink }) + badgeText(380, 70, '+10 s', C.mint, 30)],
  chess_clock: ['clock', () => g('translate(240 230)', shadow(0, 70, 190, 14), rect(-190, -40, 380, 110, 18, C.wood), clockFace(-90, 0, 62, { rim: C.mint, noShadow: true }), clockFace(90, 0, 62, { rim: C.red, noShadow: true }), rect(-118, -64, 56, 22, 8, C.steel), rect(62, -54, 56, 12, 6, C.steel)) + arrow('M170 90 C220 50 260 50 310 90', C.yellow) + P('M326 102 L298 84 L324 70 Z', C.yellow)],
  pressure_cooker: ['clock', () => pot(240, 230, 1.05) + smokePuff(160, 100, 0.7, '#ffffff') + smokePuff(320, 80, 0.8, '#ffffff') + clockFace(240, 236, 42, { rim: C.red, noShadow: true }) + text(400, 300, '-5 s', C.yellow, 40)],
  speed_bet: ['clock', () => stopwatch(170, 190, 90, C.gold) + speedLines(330, 140, 4, 100, 30) + coin(370, 260, 34) + coin(420, 210, 26) + text(380, 90, 'BET!', C.yellow, 46)],
  compass: ['intel', () => compassRose(190, 180, 1.05) + chip(370, 300, 0.7, { enemy: true, face: 'q' }) + `<path d="M250 180 H430 M370 60 V240" stroke="#fff6b3" stroke-width="6" stroke-dasharray="12 10" stroke-linecap="round" opacity="0.8"/>` + flagOnPole(420, 150, 0.4, C.red)],
  survey: ['intel', () => clipboard(150, 190, 0.95, -6) + `<g opacity="0.85">${mine(330, 300, 0.45)}</g>` + `<g opacity="0.85">${pit(410, 230, 0.4)}</g>` + springCoil(300, 200, 0.4) + text(370, 110, '1·0·2', C.yellow, 40)],
  tracer: ['intel', () => chip(250, 300, 1.05, { enemy: true, face: 'q' }) + `<g transform="translate(250 196)">${circle(0, 0, 18, C.red, ' stroke-width="5"')}${`<circle r="34" fill="none" stroke="${C.red}" stroke-width="5" opacity="0.6"/>`}</g>` + sonarArcs(250, 196, 3, '#ffb3b3') + magnifier(110, 130, 0.55, -30) + text(400, 100, '?', C.white, 54)],
  spotter: ['intel', () => chip(170, 320, 1, { face: 'star' }) + binoculars(170, 150, 0.85) + chip(380, 300, 0.7, { enemy: true, face: 'q' }) + `<path d="M230 150 L350 230" stroke="#fff6b3" stroke-width="8" stroke-dasharray="10 8" stroke-linecap="round"/>` + text(390, 160, 'OFFICER', C.yellow, 28)],
  cards_on_the_table: ['intel', () => g('translate(240 270)', rect(-210, -10, 420, 30, 10, C.wood)) + card(120, 170, 0.7, -10, { art: C.mint }) + card(200, 160, 0.7, -2, { art: C.pink }) + card(280, 160, 0.7, 4, { art: C.blue }) + card(360, 170, 0.7, 12, { art: C.gold }) + eye(240, 60, 0.6)],
  glimpse: ['intel', () => cardBack(150, 190, 0.9, -12) + card(250, 180, 0.9, 0, { art: C.pink }) + cardBack(350, 190, 0.9, 12) + eye(250, 70, 0.7) + sparkles([[390, 80, 14, C.yellow]])],
  foresight: ['intel', () => crystalBall(200, 200, 1.05) + g('translate(200 170) scale(0.5)', card(0, 0, 1, 0, { art: C.gold })) + cardBack(380, 250, 0.7, 14) + arrow('M300 120 C340 100 380 130 380 170', C.yellow) + sparkles([[100, 80, 14, C.white], [300, 60, 12, C.yellow]])],
  lunge: ['tactics', () => chip(150, 300, 0.95, { face: 'star' }) + arrow('M200 230 L320 120', C.yellow) + P('M338 102 L300 114 L326 140 Z', C.yellow) + chip(380, 140, 0.65, { enemy: true, face: 'q', noShadow: true }) + text(110, 110, '45°', C.white, 40)],
  knight_hop: ['tactics', () => chip(120, 320, 0.8, { face: 'star' }) + arrow('M120 230 V120 H300', C.yellow) + P('M320 120 L292 100 V140 Z', C.yellow) + chip(380, 190, 0.7, { face: 'star', noShadow: true }) + text(240, 90, 'HOP!', C.yellow, 44) + chip(220, 320, 0.55, { enemy: true, face: 'q' })],
  shove: ['tactics', () => chip(150, 300, 0.95, { face: 'star' }) + hand(250, 220, 0.9, 90) + chip(360, 290, 0.8, { enemy: true, face: 'q', rot: 14 }) + speedLines(460, 230, 3, 60, 30) + text(260, 110, 'SHOVE!', C.yellow, 44)],
  grappling_hook: ['tactics', () => chip(110, 310, 0.85, { face: 'star' }) + rope('M150 210 C220 170 300 170 350 200') + hook(370, 210, 0.7, 30) + chip(400, 320, 0.6, { enemy: true, face: 'q', rot: -12 }) + arrow('M330 300 L230 300', C.yellow) + P('M210 300 L236 284 V316 Z', C.yellow)],
  shockwave: ['tactics', () => `<circle cx="240" cy="230" r="40" fill="#ffffff" opacity="0.5"/>` + [70, 110, 150].map((r) => `<circle cx="240" cy="230" r="${r}" fill="none" stroke="#fff" stroke-width="8" opacity="${1 - r / 220}"/>`).join('') + chip(70, 300, 0.6, { enemy: true, face: 'q', rot: -16 }) + chip(410, 300, 0.6, { face: 'star', rot: 16 }) + bolt(240, 200, 0.6)],
  pincer: ['tactics', () => chip(110, 300, 0.85, { face: 'star' }) + chip(370, 300, 0.85, { face: 'star' }) + chip(240, 300, 0.75, { enemy: true, face: 'q' }) + ice(240, 300, 0.6) + arrow('M150 170 C190 140 210 140 220 160', C.yellow) + arrow('M330 170 C290 140 270 140 260 160', C.yellow) + text(240, 90, 'PINCER', C.yellow, 40)],
  hit_and_run: ['tactics', () => chip(160, 300, 0.9, { face: 'star' }) + arrow('M200 220 C260 140 320 150 350 210', C.yellow) + arrow('M340 250 C300 300 250 300 210 270', C.mint) + P('M196 260 L226 260 L210 286 Z', C.mint) + `<g opacity="0.7">${chip(380, 300, 0.6, { enemy: true, face: 'q', rot: 30 })}</g>` + text(380, 110, 'POW!', C.yellow, 44)],
  escort: ['tactics', () => chip(300, 300, 0.9, { face: 'chevron', badge: C.gold }) + chip(160, 320, 0.7, { face: 'star' }) + arrow('M300 210 V120', C.yellow) + P('M300 100 L280 128 H320 Z', C.yellow) + `<path d="M160 230 C170 180 220 170 260 200" fill="none" stroke="#fff" stroke-width="7" stroke-dasharray="10 8" stroke-linecap="round"/>` + text(400, 200, 'FOLLOW', C.white, 28)],
  dig_in: ['tactics', () => sandbag(140, 300, 1.2) + sandbag(260, 310, 1.2) + sandbag(380, 300, 1.2) + sandbag(200, 270, 1.1) + sandbag(320, 270, 1.1) + chip(260, 230, 0.6, { face: 'star', noShadow: true }) + card(380, 120, 0.55, 12, { art: C.mint }) + card(320, 110, 0.55, -6, { art: C.pink }) + text(110, 110, '+2', C.yellow, 54)],
  double_or_nothing: ['tactics', () => coin(170, 170, 66) + text(170, 186, 'x2', C.white, 46) + card(330, 160, 0.7, 10, { art: C.mint }) + card(390, 200, 0.7, 20, { art: C.blue }) + chip(240, 320, 0.6, { face: 'star' }) + text(390, 330, 'OR 0', C.red, 36)],
  resistance: ['tactics', () => [100, 200, 300, 390].map((x, i) => chip(x, 320 - (i % 2) * 14, 0.6, { face: 'chevron' })).join('') + flagOnPole(240, 200, 0.75, C.red) + text(240, 70, 'RISE UP!', C.yellow, 40)],
  sapper: ['tactics', () => chip(170, 320, 0.85, { face: 'chevron' }) + dynamite(170, 200, 0.9, -10) + chip(340, 320, 0.85, { enemy: true, face: 'q' }) + sparkle(250, 120, 30, C.yellow) + sparkle(250, 120, 14, C.orange) + text(380, 110, 'BOOM', C.red, 44)],
  sharpshooter: ['tactics', () => chip(110, 320, 0.8, { face: 'star' }) + crosshair(340, 230, 70) + chip(340, 300, 0.7, { enemy: true, face: 'q', noShadow: true }) + `<path d="M150 250 L270 240" stroke="#fff6b3" stroke-width="5" stroke-dasharray="6 8"/>` + text(140, 110, 'PVT?', C.yellow, 40)],
  provoke: ['tactics', () => chip(150, 310, 0.9, { face: 'star' }) + chip(340, 310, 0.9, { enemy: true, face: 'q' }) + `<g transform="translate(340 150)">${P('M-90 -50 H90 V30 H20 L0 60 L-20 30 H-90Z', PAPER)}${text(0, 4, 'COME ON!', C.red, 30)}</g>` + `<path d="M260 230 l20 -16 M280 250 l20 -8" stroke="#fff" stroke-width="7" stroke-linecap="round"/>`],
  supply_cache: ['tactics', () => parachute(240, 90, 0.8, C.gold) + crate(240, 240, 1) + card(120, 290, 0.5, -18, { art: C.mint }) + card(370, 290, 0.5, 16, { art: C.pink }) + `<path d="M40 330 H440" stroke="#fff" stroke-width="5" stroke-dasharray="14 10" opacity="0.7"/>`],
  spoils_of_war: ['tactics', () => chipStack(150, 300, 3, C.gold) + card(250, 200, 0.75, -8, { art: C.gold }) + card(330, 210, 0.75, 10, { art: C.mint }) + g('translate(390 300)', P('M-50 -10 L-20 -50 H20 L50 -10 L30 30 H-30 Z', C.gold)) + sparkles([[120, 80, 16, C.yellow], [400, 90, 12, C.white]])],
  borrow: ['tactics', () => hand(120, 230, 0.9, 40) + card(220, 170, 0.8, -8, { art: C.blue }) + g('translate(330 180) rotate(8)', `<rect x="-50" y="-70" width="100" height="140" rx="14" fill="none" stroke="#fff" stroke-width="6" stroke-dasharray="12 10"/>`) + arrow('M260 300 C320 330 380 300 400 250', C.yellow) + clockFace(410, 90, 34, { rim: C.mint, noShadow: true })],
  card_duel: ['tactics', () => card(130, 200, 0.95, -14, { art: C.gold }) + card(350, 200, 0.95, 14, { art: '#b9c2d6' }) + swords(240, 170, 0.75) + text(240, 330, 'DUEL!', C.yellow, 42)],
  ante: ['tactics', () => pot(240, 250, 1) + card(200, 170, 0.65, -14, { art: C.pink }) + card(280, 165, 0.65, 12, { art: C.blue }) + coin(110, 300, 26) + coin(380, 300, 26) + text(240, 70, 'ANTE UP', C.yellow, 40)],
  ice_patch: ['trap', () => iceTile(240, 240, 1.2) + chip(220, 230, 0.75, { enemy: true, face: 'q', rot: -22 }) + speedLines(370, 190, 3, 70, 26, '#dff7ff') + snowflake(100, 100, 1.4) + snowflake(400, 80, 1)],
  barrage: ['trap', () => crosshair(240, 220, 90, C.red) + [[170, 80], [250, 56], [330, 86]].map(([x, y]) => g(`translate(${x} ${y}) rotate(12)`, P('M-14 -34 H14 V14 C14 30 4 40 0 44 C-4 40 -14 30 -14 14 Z', C.steel), P('M-14 -34 L-26 -50 H26 L14 -34 Z', C.red, ' stroke-width="5"'), shine('M-8 -26 h5 v34 h-5z', 0.5)) + `<path d="M${x - 26} ${y - 70} l10 18 M${x + 22} ${y - 72} l-8 18" stroke="#fff" stroke-width="5" stroke-linecap="round" opacity="0.8"/>`).join('') + chip(240, 290, 0.6, { enemy: true, face: 'q' })],
  no_retreat: ['trap', () => chip(240, 300, 0.95, { enemy: true, face: 'q' }) + arrow('M240 200 V110', C.white) + P('M240 90 L218 120 H262 Z', C.white) + noSign(240, 140, 74) + text(110, 110, 'NO!', C.yellow, 46)],
  pitfall: ['trap', () => pit(240, 260, 1.4) + chip(240, 220, 0.7, { enemy: true, face: 'q', rot: 25, noShadow: true }) + `<path d="M160 120 C200 90 280 90 320 120" fill="none" stroke="#fff" stroke-width="6" stroke-dasharray="10 8" stroke-linecap="round"/>` + text(400, 90, '!', C.white, 56)],
  fatigue: ['trap', () => chip(240, 310, 1.05, { enemy: true, face: 'chevron' }) + g('translate(240 140)', P('M-70 -20 C-70 -60 70 -60 70 -20 L60 10 H-60 Z', C.grey), text(0, -6, '-1', C.red, 44)) + `<path d="M330 200 q14 -10 28 0 q14 10 28 0" fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round"/>` + zzz(110, 220, 0.6)],
  dead_mans_switch: ['trap', () => g('translate(220 220)', rect(-60, -30, 120, 90, 18, C.dark), circle(0, -30, 34, C.red), shine('M-20 -50 q10 -12 26 -12 q-14 8 -18 20z', 0.6)) + hand(220, 120, 0.8, 180) + snowflake(380, 120, 1.6) + snowflake(400, 260, 1.1) + text(110, 90, '!!', C.yellow, 50)],
  lullaby: ['trap', () => moon(370, 100, 1.1) + chip(220, 310, 1, { enemy: true, face: 'q' }) + zzz(250, 160, 0.9) + `<g transform="translate(110 150)">${line('M0 -30 V20', 6, C.white)}${ellipse(-10, 24, 14, 10, C.white)}${line('M0 -30 L24 -20', 6, C.white)}</g>` + sparkles([[420, 220, 12, C.white], [140, 70, 10, C.yellow]])],
  intercept: ['trap', () => net(160, 170, 1, -30) + card(280, 140, 0.65, 24, { art: C.pink }) + card(380, 220, 0.6, -8, { art: C.pink }) + arrow('M310 190 C340 220 350 240 360 250', C.yellow) + text(380, 330, 'COPY!', C.yellow, 36)],
  trojan_horse: ['trap', () => toyHorse(220, 220, 0.95) + card(390, 140, 0.55, 14, { art: C.gold, icon: text(0, -10, '?', C.yellow, 40) }) + text(390, 310, '-20 s', C.red, 36)],
  spy_patrol: ['trap', () => chip(190, 310, 1, { enemy: true, face: 'spy' }) + noSign(190, 200, 70) + searchlight(380, 280, 0.6) + text(380, 100, 'HALT', C.yellow, 44)],
  arson: ['trap', () => card(240, 200, 1.05, -6, { art: C.blue }) + flame(240, 170, 1) + smokePuff(130, 90, 0.6) + smokePuff(350, 70, 0.7) + text(390, 320, 'BURN!', C.red, 36)],
  bait: ['trap', () => line('M300 0 V160', 6, '#ffffff') + hook(300, 230, 0.6, 0) + chip(300, 260, 0.6, { face: 'star', noShadow: true }) + chip(120, 320, 0.75, { enemy: true, face: 'q', rot: 20 }) + ice(120, 320, 0.55) + text(400, 100, 'BAIT', C.yellow, 40)],
  wildfire: ['trap', () => flame(140, 260, 0.9) + flame(240, 240, 1.15) + flame(340, 260, 0.9) + flame(420, 300, 0.55) + flame(70, 310, 0.5) + smokePuff(240, 80, 0.8, '#b8b0cf')],
  hand_swap: ['trap', () => hand(110, 220, 0.85, 50) + hand(370, 220, 0.85, -50) + card(180, 150, 0.6, -14, { art: C.pink }) + card(300, 150, 0.6, 14, { art: C.blue }) + arrow('M190 260 C230 290 260 290 300 260', C.yellow) + arrow('M300 90 C260 60 220 60 180 90', C.mint) + text(240, 340, 'SWAP!', C.yellow, 36)],
  double_cross: ['trap', () => chip(160, 310, 0.95, { enemy: true, face: 'spy' }) + arrow('M200 200 C260 100 360 120 340 220', C.yellow) + P('M330 244 L320 210 L352 222 Z', C.yellow) + chip(360, 320, 0.75, { face: 'spy', badge: C.blue }) + text(110, 110, 'X', C.red, 64)],
  toll_booth: ['trap', () => gate(260, 230, 0.95) + coin(130, 120, 34) + card(380, 110, 0.5, 14, { art: C.pink }) + text(260, 330, 'STOP', C.red, 36)],
  reshuffle: ['trap', () => cardBack(170, 200, 0.85, -20) + cardBack(240, 190, 0.85, 0, C.pink) + cardBack(310, 200, 0.85, 20, C.blue) + `<path d="M120 90 C200 30 290 30 360 90" fill="none" stroke="#fff" stroke-width="8" stroke-linecap="round"/>` + P('M370 100 L340 92 L358 70 Z', '#fff') + `<path d="M360 320 C290 360 200 360 120 320" fill="none" stroke="#fff" stroke-width="8" stroke-linecap="round"/>`],
  backfire: ['trap', () => card(150, 200, 0.95, -10, { art: C.pink }) + boomerang(320, 170, 0.9, 20) + arrow('M330 260 C280 320 200 320 170 290', C.yellow) + P('M156 278 L188 286 L168 310 Z', C.yellow) + text(380, 320, 'OOPS', C.red, 36)],
  mimicry: ['trap', () => chameleon(240, 250, 1) + card(120, 120, 0.55, -10, { art: C.mint }) + card(360, 120, 0.55, 10, { art: C.mint }) + `<path d="M180 120 H300" stroke="#fff" stroke-width="6" stroke-dasharray="10 8" stroke-linecap="round"/>`],
  scramble: ['support', () => chip(130, 310, 0.75, { face: 'q' }) + chip(240, 300, 0.75, { face: 'q' }) + chip(350, 310, 0.75, { face: 'q' }) + [['CPT', 120, 120, -14], ['MAJ', 240, 90, 8], ['SGT', 360, 130, 18]].map(([w, x, y, r]) => g(`translate(${x} ${y}) rotate(${r})`, rect(-46, -24, 92, 48, 12, PAPER), text(0, 12, w, C.purple, 30, ' stroke-width="0"'))).join('') + `<path d="M150 170 C200 210 280 150 330 200" fill="none" stroke="#fff" stroke-width="6" stroke-dasharray="10 8" stroke-linecap="round"/>`],
  adrenaline: ['support', () => chip(200, 310, 1.05, { face: 'chevron' }) + heart(330, 150, 0.9) + bolt(330, 150, 0.4) + arrow('M110 250 V150', C.mint) + P('M110 126 L88 158 H132 Z', C.mint) + text(410, 300, '+1', C.yellow, 48)],
  battle_plan: ['support', () => mapSheet(240, 180, 1, -4) + chip(110, 320, 0.55, { face: 'chevron', badge: C.gold }) + shield(400, 280, 0.45, C.blue)],
  deflector: ['support', () => shield(170, 210, 0.95, C.blue) + card(380, 120, 0.55, 30, { art: C.pink }) + arrow('M340 160 L250 200', C.yellow) + arrow('M250 220 L370 280', C.mint) + P('M390 292 L356 292 L370 262 Z', C.mint) + sparkles([[250, 210, 20, C.white]])],
  investment: ['support', () => piggy(200, 230, 1) + clockFace(380, 130, 52, { rim: C.mint, noShadow: true }) + card(380, 290, 0.5, 14, { art: C.gold }) + card(420, 270, 0.5, 24, { art: C.mint }) + text(200, 90, '4', C.yellow, 56)],
  body_double: ['support', () => chip(160, 310, 0.95, { face: 'flag' }) + chip(330, 310, 0.95, { face: 'star' }) + g('translate(245 160)', mask(0, 0, 1.1, INK)) + arrow('M190 210 C230 240 270 240 300 210', C.yellow) + arrow('M300 110 C270 80 230 80 190 110', C.mint)],
  escape_tunnel: ['support', () => ladderHole(240, 290, 1.1) + chip(240, 200, 0.7, { face: 'star', noShadow: true }) + arrow('M330 160 C380 140 420 180 420 230', C.yellow) + text(110, 110, 'POOF', C.white, 40)],
  pontoon: ['support', () => waves(240, 290, 460, 1) + planks(240, 230, 320) + chip(240, 210, 0.65, { face: 'star' }) + barricade(420, 150, 0.45)],
  reserve: ['support', () => envelope(220, 210, 1.05, -6) + card(220, 150, 0.6, 6, { art: C.gold }) + card(380, 280, 0.45, 14, { art: '#c9c4d9', icon: text(0, -10, '0', C.white, 36) }) + text(380, 100, 'LATER', C.yellow, 36)],
  rally_to_the_colors: ['support', () => flagOnPole(240, 300, 1, C.red) + chip(110, 320, 0.65, { face: 'star' }) + chip(380, 320, 0.65, { face: 'star' }) + shield(110, 200, 0.35, C.blue) + shield(380, 200, 0.35, C.blue) + sparkles([[300, 70, 16, C.yellow]])],
};

let fontFace = '';

// The SVG is drawn as an image, which can't see the page's fonts: embed Lilita One in it.
function svgFor(id) {
  const [kind, draw] = SCENES[id];
  if (!fontFace) {
    const font = fs.readFileSync(path.join(ROOT, 'assets', 'fonts', 'LilitaOne-Regular.ttf')).toString('base64');
    fontFace = `<style>@font-face{font-family:'Lilita One';src:url(data:font/ttf;base64,${font}) format('truetype')}</style>`;
  }
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${W} ${H}" width="${W * PX}" height="${H * PX}"><defs>${fontFace}</defs>${backdrop(kind)}${draw()}</svg>`;
}

async function main() {
  const args = process.argv.slice(2);
  const opt = (name) => { const i = args.indexOf(name); return i >= 0 ? args[i + 1] : null; };
  const only = opt('--only') ? opt('--only').split(',') : null;
  const sheet = opt('--sheet');
  const ids = Object.keys(SCENES).filter((id) => !only || only.includes(id));
  fs.mkdirSync(OUT, { recursive: true });
  const font = fs.readFileSync(path.join(ROOT, 'assets', 'fonts', 'LilitaOne-Regular.ttf')).toString('base64');
  const puppeteer = require('puppeteer-core');
  const browser = await puppeteer.launch({ executablePath: BROWSER, headless: 'new' });
  const page = await browser.newPage();
  await page.setViewport({ width: W * PX, height: H * PX, deviceScaleFactor: 1 });
  await page.setContent(`<!DOCTYPE html><html><head><style>@font-face{font-family:'Lilita One';src:url(data:font/ttf;base64,${font})}html,body{margin:0;background:#000}</style></head><body><canvas id="c" width="${OUT_W}" height="${OUT_H}"></canvas></body></html>`);
  await page.evaluate(() => document.fonts.load("40px 'Lilita One'"));
  for (const id of ids) {
    const svg = svgFor(id);
    // Draw the SVG (with the embedded font available) onto a canvas and export WebP.
    const dataUrl = await page.evaluate(async (markup, w, h) => {
      const blob = new Blob([markup], { type: 'image/svg+xml' });
      const url = URL.createObjectURL(blob);
      const img = new Image();
      await new Promise((ok, fail) => { img.onload = ok; img.onerror = fail; img.src = url; });
      await new Promise((ok) => setTimeout(ok, 60)); // let the embedded font settle
      const canvas = document.getElementById('c');
      const ctx = canvas.getContext('2d');
      ctx.imageSmoothingQuality = 'high';
      ctx.clearRect(0, 0, w, h);
      ctx.drawImage(img, 0, 0, w, h);
      URL.revokeObjectURL(url);
      return canvas.toDataURL('image/webp', 0.88);
    }, svg, OUT_W, OUT_H);
    fs.writeFileSync(path.join(OUT, `${id}.webp`), Buffer.from(dataUrl.split(',')[1], 'base64'));
    console.log('wrote', id);
  }
  if (sheet) {
    // A contact sheet of every illustration, for review.
    const cols = 7;
    const cell = 224;
    const rows = Math.ceil(ids.length / cols);
    const imgs = ids.map((id) => `<figure style="margin:0;position:relative"><img src="data:image/webp;base64,${fs.readFileSync(path.join(OUT, id + '.webp')).toString('base64')}" width="${cell}" height="${cell * 0.75}"><figcaption style="position:absolute;left:4px;bottom:2px;font:bold 12px sans-serif;color:#fff;text-shadow:0 0 3px #000">${id}</figcaption></figure>`).join('');
    await page.setViewport({ width: cols * cell, height: Math.ceil(rows * cell * 0.75), deviceScaleFactor: 1 });
    await page.setContent(`<html><body style="margin:0;display:grid;grid-template-columns:repeat(${cols},${cell}px)">${imgs}</body></html>`);
    await page.screenshot({ path: sheet, fullPage: true });
    console.log('sheet', sheet);
  }
  await browser.close();
}

if (require.main === module) {
  main().catch((e) => { console.error(e); process.exit(1); });
}

module.exports = { SCENES, svgFor };
