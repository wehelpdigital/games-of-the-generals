// Icon packs, second set (part A): Buhay Pinoy, Pasko, Grandmaster, Card Sharp, Garden Bugs,
// Wild Weather, 8-Bit Quest, Retro Sunset, Clockwork, Olympus, Outbreak. See more_icon_packs.js.

module.exports = function packsA(c) {
  const { fmt, P, fill, ink, shape, stroke, circ, ell, rect, polar, lw, starPoints, faceted, mysteryMark, pennant, INK, GOLD, SILVER,
    Q, PN, ellPath, under, clip, lin, nid, heartPath, pixelize, inPoly, stripedBar, neonRing, barBox, UNK } = c;

  // --- Buhay Pinoy ---------------------------------------------------------------------------------

  function sampaguita(cx, cy, r) {
    const w = Math.max(3, lw(r) * 0.55);
    let back = '';
    let front = '';
    for (let i = 0; i < 8; i++) {
      const a = i * 45 + 22.5;
      const [x, y] = polar(cx, cy, r * 0.5, a);
      back += ell(x, y, r * 0.25 + w / 2, r * 0.5 + w / 2, INK, 0, a + 90);
      front += ell(x, y, r * 0.25, r * 0.5, i % 2 ? '#ffffff' : '#f0ecf8', 0, a + 90);
    }
    return back + front + circ(cx, cy, r * 0.24, '#e6efa0', w * 0.8) + circ(cx, cy, r * 0.09, '#b8c860');
  }

  function salakot(cx, cy, r) {
    const q = Q(cx, cy, r);
    const d = `M${q(-1.02, 0.34)} L${q(-0.06, -0.72)} Q${q(0, -0.78)} ${q(0.06, -0.72)} L${q(1.02, 0.34)} Q${q(0, 0.7)} ${q(-1.02, 0.34)} Z`;
    let weave = '';
    for (let i = -3; i <= 3; i++) weave += stroke(`M${q(0, -0.74)} L${q(i * 0.32, 0.6)}`, '#a8702a', Math.max(2, r * 0.05));
    weave += stroke(`M${q(-0.6, -0.04)} Q${q(0, 0.18)} ${q(0.6, -0.04)}`, '#a8702a', Math.max(2, r * 0.05));
    return fill(d, '#e8b860') + clip(nid('sk'), d, weave) + ink(d, lw(r)) + circ(cx, cy - r * 0.74, r * 0.12, '#a8702a', lw(r) * 0.5);
  }

  function mango(cx, cy, r) {
    const q = Q(cx, cy, r);
    const d = `M${q(-0.05, -0.72)} C${q(0.78, -0.82)} ${q(0.98, 0.42)} ${q(0.2, 0.8)} C${q(-0.52, 1.02)} ${q(-0.98, 0.2)} ${q(-0.05, -0.72)} Z`;
    return fill(d, '#ffc93c') + clip(nid('mg'), d, ell(cx - r * 0.35, cy + r * 0.35, r * 0.6, r * 0.5, '#ff8a1f', 0, 0, 'opacity="0.75"')) +
      ell(cx + r * 0.25, cy - r * 0.3, r * 0.15, r * 0.25, '#ffffff', 0, 30, 'opacity="0.6"') + ink(d, lw(r)) +
      stroke(`M${q(-0.05, -0.72)} L${q(0.0, -0.95)}`, INK, lw(r) * 0.7) + ell(cx + r * 0.32, cy - r * 0.9, r * 0.32, r * 0.14, '#3fae4a', lw(r) * 0.5, -20);
  }

  function banigBar(cx, cy, big) {
    const [w, h] = barBox(big);
    const cols = ['#e83a9a', '#2fae6a', '#ffcf3f', '#8a4ad6'];
    let s = rect(cx - w / 2, cy - h / 2, w, h, h * 0.3, '#e8c890', 0);
    const n = 6;
    for (let i = 0; i < n; i++) {
      const x = cx - w / 2 + (i + 0.5) * (w / n);
      const d = h * 0.32;
      s += fill(P([[x, cy - d], [x + d, cy], [x, cy + d], [x - d, cy]]), cols[i % 4]);
    }
    s += rect(cx - w / 2, cy - h / 2, w, h * 0.16, 0, '#c8203a') + rect(cx - w / 2, cy + h / 2 - h * 0.16, w, h * 0.16, 0, '#c8203a');
    return s + rect(cx - w / 2, cy - h / 2, w, h, h * 0.3, 'none', 7);
  }

  function jeepney() {
    return rect(52, 54, 152, 28, 12, '#e8344e', 7) + fill('M118 54 L128 34 L138 54 Z', '#ffcf3f') + ink('M118 54 L128 34 L138 54 Z', 5) +
      rect(44, 72, 168, 124, 18, '#dfe3ee', 9) + rect(48, 132, 40, 10, 4, '#ffcf3f', 0) + rect(168, 132, 40, 10, 4, '#3d8bff', 0) +
      rect(66, 86, 124, 42, 8, '#2a3a5a', 6) + stroke('M80 118 L102 92 M98 120 L116 96', '#ffffff', 4, 'opacity="0.55"') +
      rect(96, 144, 64, 36, 6, '#a9b2c8', 5) + stroke('M108 148 V176 M120 148 V176 M132 148 V176 M144 148 V176', '#6a7088', 3) +
      circ(70, 160, 15, '#fff3b8', 6) + circ(186, 160, 15, '#fff3b8', 6) + circ(66, 156, 4, '#ffffff') + circ(182, 156, 4, '#ffffff') +
      rect(36, 184, 184, 16, 6, '#c8ccd8', 6) + rect(30, 92, 14, 22, 4, '#a9b2c8', 4) + rect(212, 92, 14, 22, 4, '#a9b2c8', 4);
  }

  function banderitasFlag() {
    const b = (t) => [(1 - t) ** 2 * 76 + 2 * t * (1 - t) * 142 + t * t * 210, (1 - t) ** 2 * 60 + 2 * t * (1 - t) * 100 + t * t * 64];
    let s = rect(60, 40, 14, 182, 6, '#c8a050', 6) + stroke('M60 90 H74 M60 140 H74 M60 190 H74', '#8a6a2a', 3) +
      stroke('M74 60 Q142 100 210 64', INK, 4);
    const colors = ['#e8344e', '#ffcf3f', '#3d6bd6'];
    [0.22, 0.52, 0.82].forEach((t, i) => {
      const [x, y] = b(t);
      const tri = P([[x - 18, y], [x + 18, y], [x, y + 46]]);
      s += shape(tri, colors[i], 6);
    });
    return s;
  }

  const pinoy = {
    name: 'Buhay Pinoy', rarity: 'epic',
    tiers: { general: ['#e8344e', '#7a0f1f'], field: ['#2fae6a', '#0f4a2a'], company: ['#3d6bd6', '#13306a'], enlisted: ['#c8963a', '#5a3a12'],
      spy: ['#4a3a5a', '#141018'], flag: ['#fff6e4', '#f0d8a8'], unknown: UNK },
    medal: (t) => c.banigMedal(t[0], t[1]), area: { s: 0.94, dx: 0, dy: 0 },
    general: sampaguita, field: salakot, company: mango, enlisted: banigBar,
    spy: jeepney, flag: banderitasFlag, mystery: () => mysteryMark(GOLD),
  };

  // --- Pasko ---------------------------------------------------------------------------------------

  function parolMark(cx, cy, r) {
    const w = lw(r);
    return stroke(`M${fmt(cx - r * 0.28)} ${fmt(cy + r * 0.72)} L${fmt(cx - r * 0.36)} ${fmt(cy + r * 1.08)}`, INK, r * 0.22) +
      stroke(`M${fmt(cx + r * 0.28)} ${fmt(cy + r * 0.72)} L${fmt(cx + r * 0.36)} ${fmt(cy + r * 1.08)}`, INK, r * 0.22) +
      stroke(`M${fmt(cx - r * 0.28)} ${fmt(cy + r * 0.72)} L${fmt(cx - r * 0.36)} ${fmt(cy + r * 1.08)}`, '#ff9a2e', r * 0.11) +
      stroke(`M${fmt(cx + r * 0.28)} ${fmt(cy + r * 0.72)} L${fmt(cx + r * 0.36)} ${fmt(cy + r * 1.08)}`, '#ffcf3f', r * 0.11) +
      circ(cx, cy, r * 0.78, 'none', 0, `stroke="${INK}" stroke-width="${fmt(r * 0.28)}"`) +
      circ(cx, cy, r * 0.78, 'none', 0, `stroke="#e8344e" stroke-width="${fmt(r * 0.15)}"`) +
      shape(P(starPoints(cx, cy, r * 0.72, 5, 0.45)), '#ffd23f', w * 0.8) + fill(P(starPoints(cx, cy, r * 0.32, 5, 0.45)), '#fff3b8');
  }

  function xmasTree(cx, cy, r) {
    const tiers = [[-0.55, 0.2, 0.72], [-0.15, 0.55, 0.88], [0.25, 0.88, 1.0]];
    let s = rect(cx - r * 0.14, cy + r * 0.82, r * 0.28, r * 0.2, 2, '#8a5a2a', lw(r) * 0.5);
    let backs = '';
    let fronts = '';
    for (const [top, bottom, half] of tiers) {
      const d = P([[cx, cy + top * r - r * 0.35], [cx + half * r, cy + bottom * r], [cx - half * r, cy + bottom * r]]);
      backs += under(d, lw(r) * 0.5);
      fronts += fill(d, '#2fae5a');
    }
    s += backs + fronts;
    for (const [x, y, col] of [[-0.3, 0.42, '#e8344e'], [0.35, 0.72, '#3d8bff'], [0.05, 0.12, '#ffcf3f'], [-0.5, 0.82, '#ffcf3f']]) {
      s += circ(cx + x * r, cy + y * r, r * 0.09, col, lw(r) * 0.25);
    }
    return s + shape(P(starPoints(cx, cy - r * 0.92, r * 0.24, 5, 0.45)), '#ffd23f', lw(r) * 0.4);
  }

  function gift(cx, cy, r) {
    const w = lw(r);
    return rect(cx - r * 0.72, cy - r * 0.3, r * 1.44, r * 1.08, r * 0.08, '#e8344e', w * 0.8) +
      rect(cx - r * 0.82, cy - r * 0.5, r * 1.64, r * 0.3, r * 0.06, '#ff5a64', w * 0.8) +
      rect(cx - r * 0.13, cy - r * 0.5, r * 0.26, r * 1.28, 0, '#ffcf3f', w * 0.5) +
      ell(cx - r * 0.28, cy - r * 0.68, r * 0.3, r * 0.17, '#ffcf3f', w * 0.5, 25) + ell(cx + r * 0.28, cy - r * 0.68, r * 0.3, r * 0.17, '#ffcf3f', w * 0.5, -25) +
      circ(cx, cy - r * 0.62, r * 0.12, '#ffe680', w * 0.4);
  }

  function caneBar(cx, cy, big) {
    return stripedBar(cx, cy, big, '#ffffff', '#e8344e', big ? 22 : 18);
  }

  function santaHat() {
    const hat = 'M54 170 C64 104 108 54 168 60 C204 64 214 98 202 136 L188 120 C188 100 176 90 160 92 C130 96 112 130 110 170 Z';
    return shape(hat, '#e8344e', 9) + fill('M160 92 C176 90 188 100 188 120 L202 136 C210 112 206 84 186 72 Z', '#b81f2e') + ink(hat, 9) +
      circ(204, 146, 20, '#ffffff', 8) + rect(40, 160, 176, 40, 20, '#ffffff', 9) + stroke('M60 172 H196', '#e8e4f2', 6);
  }

  function stocking() {
    const sock = 'M92 76 H164 V150 C164 186 140 212 102 212 C72 212 56 196 58 180 C60 166 74 160 92 158 Z';
    return stroke('M128 40 V66', INK, 6) + circ(128, 38, 8, 'none', 0, `stroke="${INK}" stroke-width="5"`) +
      shape(sock, '#e8344e', 9) + fill('M58 182 C60 166 74 160 92 158 L96 176 C84 178 72 182 66 194 Z', '#b81f2e') + ink(sock, 9) +
      rect(84, 56, 88, 34, 14, '#ffffff', 8) + ell(150, 128, 12, 6, '#2f8f4e', 4, -30) + ell(166, 120, 12, 6, '#2f8f4e', 4, 20) +
      circ(156, 118, 6, '#ffcf3f', 3);
  }

  const pasko = {
    name: 'Pasko Parol', rarity: 'epic',
    tiers: { general: ['#2f4fae', '#0a1440'], field: ['#2f8f4e', '#0f3a1e'], company: ['#8a4ad6', '#2e1670'], enlisted: ['#c8963a', '#5a3a12'],
      spy: ['#3a3550', '#0d0b16'], flag: ['#fff6e4', '#f0d8a8'], unknown: UNK },
    medal: (t) => c.wreathMedal(t[0], t[1]), area: { s: 0.86, dx: 0, dy: -2 },
    general: parolMark, field: xmasTree, company: gift, enlisted: caneBar,
    spy: santaHat, flag: stocking, mystery: () => mysteryMark(GOLD),
  };

  // --- Grandmaster (chess) -------------------------------------------------------------------------

  const IVORY = '#f6eedc';
  const IVORY_SHADE = '#d8c8a0';
  function chessPiece(cx, cy, r, pts, extra = '') {
    const d = PN(cx, cy, r, pts);
    return fill(d, IVORY) + clip(nid('cp'), d, rect(cx + r * 0.16, cy - r * 1.1, r, r * 2.2, 0, IVORY_SHADE)) + ink(d, lw(r) * 0.8) + extra;
  }
  const QUEEN = [[-0.62, 0.95], [0.62, 0.95], [0.62, 0.76], [0.42, 0.68], [0.3, 0.02], [0.52, -0.48], [0.26, -0.3], [0.17, -0.66], [0, -0.36],
    [-0.17, -0.66], [-0.26, -0.3], [-0.52, -0.48], [-0.3, 0.02], [-0.42, 0.68], [-0.62, 0.76]];
  function queen(cx, cy, r) {
    let balls = '';
    for (const [x, y] of [[-0.52, -0.56], [-0.17, -0.74], [0.17, -0.74], [0.52, -0.56]]) balls += circ(cx + x * r, cy + y * r, r * 0.11, IVORY, lw(r) * 0.4);
    return chessPiece(cx, cy, r, QUEEN, balls + stroke(`M${fmt(cx - r * 0.34)} ${fmt(cy + r * 0.12)} H${fmt(cx + r * 0.34)}`, INK, lw(r) * 0.4));
  }
  function bishop(cx, cy, r) {
    const pts = [[-0.56, 0.95], [0.56, 0.95], [0.56, 0.76], [0.3, 0.66], [0.26, 0.24], [0.44, -0.12], [0.36, -0.46], [0, -0.82], [-0.36, -0.46],
      [-0.44, -0.12], [-0.26, 0.24], [-0.3, 0.66], [-0.56, 0.76]];
    return chessPiece(cx, cy, r, pts, circ(cx, cy - r * 0.9, r * 0.12, IVORY, lw(r) * 0.4) +
      stroke(`M${fmt(cx + r * 0.05)} ${fmt(cy - r * 0.18)} L${fmt(cx + r * 0.26)} ${fmt(cy - r * 0.5)}`, INK, lw(r) * 0.45) +
      stroke(`M${fmt(cx - r * 0.3)} ${fmt(cy + r * 0.26)} H${fmt(cx + r * 0.3)}`, INK, lw(r) * 0.4));
  }
  function rook(cx, cy, r) {
    const pts = [[-0.6, 0.95], [0.6, 0.95], [0.6, 0.74], [0.38, 0.62], [0.38, -0.3], [0.56, -0.42], [0.56, -0.86], [0.32, -0.86], [0.32, -0.64],
      [0.11, -0.64], [0.11, -0.86], [-0.11, -0.86], [-0.11, -0.64], [-0.32, -0.64], [-0.32, -0.86], [-0.56, -0.86], [-0.56, -0.42], [-0.38, -0.3],
      [-0.38, 0.62], [-0.6, 0.74]];
    return chessPiece(cx, cy, r, pts, stroke(`M${fmt(cx - r * 0.38)} ${fmt(cy - r * 0.3)} H${fmt(cx + r * 0.38)}`, INK, lw(r) * 0.4));
  }
  function checkerBar(cx, cy, big) {
    const [w, h] = barBox(big);
    const rows = big ? 2 : 1;
    const n = 8;
    const box = `M${cx - w / 2 + h / 2} ${cy - h / 2} H${cx + w / 2 - h / 2} A${h / 2} ${h / 2} 0 0 1 ${cx + w / 2 - h / 2} ${cy + h / 2} H${cx - w / 2 + h / 2} A${h / 2} ${h / 2} 0 0 1 ${cx - w / 2 + h / 2} ${cy - h / 2} Z`;
    let s = '';
    for (let j = 0; j < rows; j++) {
      for (let i = 0; i < n; i++) {
        s += rect(cx - w / 2 + (i * w) / n, cy - h / 2 + (j * h) / rows, w / n + 0.5, h / rows + 0.5, 0, (i + j) % 2 ? '#2a2236' : IVORY);
      }
    }
    return clip(nid('ck'), box, s) + ink(box, 7);
  }
  function knight() {
    const pts = [[-0.62, 0.95], [0.62, 0.95], [0.62, 0.74], [0.44, 0.64], [0.5, 0.12], [0.52, -0.3], [0.38, -0.66], [0.14, -0.94], [0.04, -0.72],
      [-0.18, -0.7], [-0.52, -0.38], [-0.7, -0.12], [-0.62, 0.04], [-0.36, 0.02], [-0.16, -0.08], [-0.12, 0.2], [-0.32, 0.5], [-0.44, 0.64], [-0.62, 0.74]];
    return chessPiece(128, 132, 92, pts, circ(128 - 0.12 * 92, 132 - 0.44 * 92, 6, INK) +
      stroke(`M${fmt(128 + 0.3 * 92)} ${fmt(132 - 0.52 * 92)} Q${fmt(128 + 0.46 * 92)} ${fmt(132 - 0.1 * 92)} ${fmt(128 + 0.4 * 92)} ${fmt(132 + 0.3 * 92)}`, INK, 4));
  }
  function king() {
    const r = 90;
    const pts = [[-0.62, 0.95], [0.62, 0.95], [0.62, 0.76], [0.42, 0.68], [0.3, 0.04], [0.5, -0.24], [0.42, -0.48], [0.1, -0.56], [0.1, -0.68],
      [0.24, -0.68], [0.24, -0.82], [0.1, -0.82], [0.1, -0.96], [-0.1, -0.96], [-0.1, -0.82], [-0.24, -0.82], [-0.24, -0.68], [-0.1, -0.68],
      [-0.1, -0.56], [-0.42, -0.48], [-0.5, -0.24], [-0.3, 0.04], [-0.42, 0.68], [-0.62, 0.76]];
    return chessPiece(128, 134, r, pts, stroke(`M${fmt(128 - r * 0.34)} ${fmt(134 + r * 0.14)} H${fmt(128 + r * 0.34)}`, INK, 4) +
      circ(128, 134 - r * 0.2, 8, '#e8344e', 3));
  }

  const chess = {
    name: 'Grandmaster', rarity: 'rare',
    tiers: { general: ['#7b4fd0', '#2c1458'], field: ['#d1394a', '#5f1018'], company: ['#3a7fe0', '#13356a'], enlisted: ['#45995a', '#163d20'],
      spy: ['#4a4a58', '#141418'], flag: ['#c8a870', '#7a5a32'], unknown: UNK },
    medal: (t) => c.checkerMedal(t[0], t[1]), area: { s: 0.88, dx: 0, dy: 0 },
    general: queen, field: bishop, company: rook, enlisted: checkerBar,
    spy: knight, flag: king, mystery: () => mysteryMark(SILVER),
  };

  // --- Card Sharp ----------------------------------------------------------------------------------

  const CARD_WHITE = '#fffdf6';
  function spade(cx, cy, r) {
    const q = Q(cx, cy, r);
    const d = `M${q(0, -0.92)} C${q(0.22, -0.62)} ${q(1.02, -0.22)} ${q(0.76, 0.34)} C${q(0.56, 0.62)} ${q(0.16, 0.56)} ${q(0.06, 0.34)} ` +
      `L${q(0.26, 0.92)} H${fmt(cx - r * 0.26)} L${q(-0.06, 0.34)} C${q(-0.16, 0.56)} ${q(-0.56, 0.62)} ${q(-0.76, 0.34)} C${q(-1.02, -0.22)} ${q(-0.22, -0.62)} ${q(0, -0.92)} Z`;
    return shape(d, CARD_WHITE, lw(r));
  }
  function heartSuit(cx, cy, r) {
    return shape(heartPath(cx, cy + r * 0.1, r * 0.95), CARD_WHITE, lw(r)) + ell(cx - r * 0.42, cy - r * 0.2, r * 0.16, r * 0.1, '#ffffff', 0, -35);
  }
  function club(cx, cy, r) {
    const parts = [ellPath(cx, cy - r * 0.42, r * 0.36, r * 0.36), ellPath(cx - r * 0.44, cy + r * 0.12, r * 0.36, r * 0.36),
      ellPath(cx + r * 0.44, cy + r * 0.12, r * 0.36, r * 0.36), P([[cx, cy], [cx + r * 0.24, cy + r * 0.92], [cx - r * 0.24, cy + r * 0.92]])];
    return parts.map((d) => under(d, lw(r) * 0.5)).join('') + parts.map((d) => fill(d, CARD_WHITE)).join('');
  }
  function diamondBar(cx, cy, big) {
    const [w, h] = barBox(big);
    let s = rect(cx - w / 2, cy - h / 2, w, h, h * 0.25, CARD_WHITE, 7);
    const n = 4;
    for (let i = 0; i < n; i++) {
      const x = cx - w / 2 + (i + 0.5) * (w / n);
      const d = h * 0.36;
      s += shape(P([[x, cy - d], [x + d * 0.75, cy], [x, cy + d], [x - d * 0.75, cy]]), '#e8344e', 3);
    }
    return s;
  }
  function jesterHat() {
    const hat = 'M60 176 C56 120 32 96 22 84 C58 82 86 104 100 132 C100 90 112 60 128 40 C144 60 156 90 156 132 C170 104 198 82 234 84 C224 96 200 120 196 176 Z';
    return shape(hat, '#8a4ad6', 9) + fill('M128 40 C144 60 156 90 156 132 L128 150 Z', '#ffcf3f') + fill('M60 176 C56 120 32 96 22 84 C58 82 86 104 100 132 L96 170 Z', '#e8344e') +
      ink(hat, 9) + rect(52, 168, 152, 30, 12, '#ffcf3f', 8) + circ(22, 84, 11, '#ffe680', 6) + circ(128, 38, 11, '#ffe680', 6) + circ(234, 84, 11, '#ffe680', 6) +
      circ(90, 183, 6, '#e8344e', 3) + circ(128, 183, 6, '#3d8bff', 3) + circ(166, 183, 6, '#2fae6a', 3);
  }
  function cardFan() {
    const card = (rot, emblem) => `<g transform="rotate(${rot} 128 210)">${rect(88, 50, 80, 112, 10, CARD_WHITE, 7)}${emblem}</g>`;
    return card(-22, spade(128, 100, 24)) + card(0, club(128, 98, 24)) + card(22, heartSuit(128, 98, 24).replace(CARD_WHITE, '#e8344e'));
  }

  const cards = {
    name: 'Card Sharp', rarity: 'rare',
    tiers: { general: ['#3a3a4e', '#0f0f18'], field: ['#e8344e', '#7a0f1f'], company: ['#2fae6a', '#0f4a2a'], enlisted: ['#3d6bd6', '#13306a'],
      spy: ['#7b4fd0', '#24104e'], flag: ['#ffd23f', '#b07a08'], unknown: UNK },
    medal: (t) => c.cardMedal(t[0], t[1]), area: { s: 0.82, dx: 0, dy: 0 },
    general: spade, field: heartSuit, company: club, enlisted: diamondBar,
    spy: jesterHat, flag: cardFan, mystery: () => mysteryMark(GOLD),
  };

  // --- Garden Bugs ---------------------------------------------------------------------------------

  function ladybug(cx, cy, r) {
    const w = lw(r);
    const body = ellPath(cx, cy + r * 0.12, r * 0.74, r * 0.8);
    return circ(cx, cy - r * 0.62, r * 0.36, '#2a2236', w * 0.7) + fill(body, '#e8344e') +
      clip(nid('lb'), body, circ(cx - r * 0.38, cy - r * 0.08, r * 0.15, '#2a2236') + circ(cx + r * 0.38, cy - r * 0.08, r * 0.15, '#2a2236') +
        circ(cx - r * 0.42, cy + r * 0.45, r * 0.14, '#2a2236') + circ(cx + r * 0.42, cy + r * 0.45, r * 0.14, '#2a2236') +
        circ(cx, cy + r * 0.62, r * 0.12, '#2a2236') + ell(cx - r * 0.35, cy - r * 0.3, r * 0.14, r * 0.08, '#ffffff', 0, -30, 'opacity="0.6"')) +
      ink(body, w) + stroke(`M${fmt(cx)} ${fmt(cy - r * 0.62)} V${fmt(cy + r * 0.9)}`, INK, w * 0.6) +
      circ(cx - r * 0.14, cy - r * 0.7, r * 0.07, '#ffffff') + circ(cx + r * 0.14, cy - r * 0.7, r * 0.07, '#ffffff');
  }
  function beeMark(cx, cy, r) {
    const w = lw(r);
    const body = ellPath(cx, cy + r * 0.12, r * 0.8, r * 0.56);
    return ell(cx - r * 0.3, cy - r * 0.48, r * 0.3, r * 0.42, '#ffffff', w * 0.6, -25, 'fill-opacity="0.95"') +
      ell(cx + r * 0.3, cy - r * 0.48, r * 0.3, r * 0.42, '#ffffff', w * 0.6, 25, 'fill-opacity="0.95"') +
      fill(body, '#ffd23f') + clip(nid('be'), body, rect(cx - r * 0.42, cy - r, r * 0.22, r * 2, 0, '#2a2236') + rect(cx + r * 0.05, cy - r, r * 0.22, r * 2, 0, '#2a2236')) +
      ink(body, w) + fill(P([[cx + r * 0.78, cy + r * 0.04], [cx + r * 1.02, cy + r * 0.14], [cx + r * 0.78, cy + r * 0.24]]), INK) +
      circ(cx - r * 0.55, cy + r * 0.02, r * 0.08, INK);
  }
  function butterflyMark(cx, cy, r) {
    const w = lw(r) * 0.7;
    return ell(cx - r * 0.42, cy - r * 0.3, r * 0.46, r * 0.4, '#ff8ec0', w, -25) + ell(cx + r * 0.42, cy - r * 0.3, r * 0.46, r * 0.4, '#ff8ec0', w, 25) +
      ell(cx - r * 0.36, cy + r * 0.38, r * 0.32, r * 0.28, '#ffd23f', w, 20) + ell(cx + r * 0.36, cy + r * 0.38, r * 0.32, r * 0.28, '#ffd23f', w, -20) +
      circ(cx - r * 0.46, cy - r * 0.34, r * 0.13, '#ffffff') + circ(cx + r * 0.46, cy - r * 0.34, r * 0.13, '#ffffff') +
      ell(cx, cy, r * 0.12, r * 0.62, '#2a2236') + stroke(`M${fmt(cx - r * 0.05)} ${fmt(cy - r * 0.55)} Q${fmt(cx - r * 0.2)} ${fmt(cy - r * 0.95)} ${fmt(cx - r * 0.4)} ${fmt(cy - r * 0.98)} ` +
        `M${fmt(cx + r * 0.05)} ${fmt(cy - r * 0.55)} Q${fmt(cx + r * 0.2)} ${fmt(cy - r * 0.95)} ${fmt(cx + r * 0.4)} ${fmt(cy - r * 0.98)}`, INK, Math.max(2.5, r * 0.07));
  }
  function caterpillar(cx, cy, big) {
    const [w, h] = barBox(big);
    const n = 6;
    const seg = (w - h) / n;
    let backs = '';
    let fronts = '';
    for (let i = 0; i < n; i++) {
      const x = cx - w / 2 + h * 0.5 + i * seg + seg * 0.5;
      backs += circ(x, cy, h * 0.5 + 3.5, INK);
      fronts += circ(x, cy, h * 0.5, i % 2 ? '#7bd65a' : '#5cbf4a') + circ(x - h * 0.14, cy - h * 0.18, h * 0.12, '#c8f5a0');
    }
    const hx = cx + w / 2 - h * 0.5;
    return backs + circ(hx, cy, h * 0.56 + 3.5, INK) + fronts + circ(hx, cy, h * 0.56, '#9be15d') + circ(hx + h * 0.12, cy - h * 0.1, h * 0.1, INK) +
      stroke(`M${fmt(hx)} ${fmt(cy - h * 0.5)} L${fmt(hx + h * 0.2)} ${fmt(cy - h * 0.9)}`, INK, 3);
  }
  function snail() {
    const body = 'M40 196 C60 186 92 184 120 186 L196 186 C214 186 224 196 220 206 H48 C40 206 36 200 40 196 Z';
    let spiral = '';
    for (let i = 0; i <= 50; i++) {
      const a = i * 0.36;
      const rr = 6 + i * 1.12;
      spiral += `${i === 0 ? 'M' : 'L'}${fmt(132 + Math.cos(a) * rr)} ${fmt(130 + Math.sin(a) * rr)} `;
    }
    return shape(body, '#b8c890', 8) + stroke('M196 188 L204 140 M208 190 L222 146', INK, 6) + circ(204, 138, 7, '#2a2236') + circ(222, 144, 7, '#2a2236') +
      circ(132, 130, 64, '#e8a050', 9) + stroke(spiral, '#a8602a', 7) + ell(110, 100, 14, 8, '#ffffff', 0, -30, 'opacity="0.5"');
  }
  function sunflower() {
    let petals = '';
    for (let i = 0; i < 14; i++) {
      const a = (i * 360) / 14;
      const [x, y] = polar(128, 92, 44, a);
      petals += ell(x, y, 13, 26, '#ffd23f', 5, a + 90);
    }
    return stroke('M128 120 C126 160 132 190 128 224', INK, 16) + stroke('M128 120 C126 160 132 190 128 224', '#3fa04a', 8) +
      ell(100, 186, 22, 10, '#5cbf4a', 6, -30) + ell(156, 172, 22, 10, '#5cbf4a', 6, 30) + petals + circ(128, 92, 30, '#8a5a2a', 7) +
      circ(118, 84, 4, '#5a3a1a') + circ(134, 82, 4, '#5a3a1a') + circ(126, 98, 4, '#5a3a1a') + circ(140, 96, 4, '#5a3a1a');
  }

  const bugs = {
    name: 'Garden Bugs', rarity: 'rare',
    tiers: { general: ['#3fae6a', '#0f4a22'], field: ['#4fb3ff', '#13508a'], company: ['#9b5cf0', '#3a1670'], enlisted: ['#b8864a', '#4e3014'],
      spy: ['#3a4a2a', '#101808'], flag: ['#fff4dc', '#e6cf9c'], unknown: UNK },
    medal: (t) => c.scallopMedal(t[0], t[1], 16, '#ffd6ea', 0.62), area: { s: 0.9, dx: 0, dy: 0 },
    general: ladybug, field: beeMark, company: butterflyMark, enlisted: caterpillar,
    spy: snail, flag: sunflower, mystery: () => mysteryMark(GOLD),
  };

  // --- Wild Weather --------------------------------------------------------------------------------

  function sunMark(cx, cy, r) {
    const w = lw(r);
    let rays = '';
    for (let i = 0; i < 10; i++) {
      const a = i * 36;
      rays += shape(P([polar(cx, cy, r * 0.98, a), polar(cx, cy, r * 0.58, a + 13), polar(cx, cy, r * 0.58, a - 13)]), '#ffd23f', w * 0.55);
    }
    return rays + circ(cx, cy, r * 0.58, '#ffe680', w) + circ(cx - r * 0.18, cy - r * 0.18, r * 0.18, '#fffbe6');
  }
  function stormCloud(cx, cy, r) {
    const parts = [ellPath(cx - r * 0.42, cy - r * 0.05, r * 0.38, r * 0.36), ellPath(cx + r * 0.05, cy - r * 0.32, r * 0.48, r * 0.46),
      ellPath(cx + r * 0.5, cy - r * 0.02, r * 0.36, r * 0.34), `M${fmt(cx - r * 0.8)} ${fmt(cy)} H${fmt(cx + r * 0.84)} V${fmt(cy + r * 0.32)} H${fmt(cx - r * 0.8)} Z`];
    const bolt = P([[cx + r * 0.05, cy + r * 0.25], [cx - r * 0.28, cy + r * 0.66], [cx - r * 0.02, cy + r * 0.66], [cx - r * 0.18, cy + r * 1.02],
      [cx + r * 0.3, cy + r * 0.52], [cx + r * 0.04, cy + r * 0.52], [cx + r * 0.18, cy + r * 0.25]]);
    return shape(bolt, '#ffd23f', lw(r) * 0.6) + parts.map((d) => under(d, lw(r) * 0.5)).join('') + parts.map((d) => fill(d, '#f4f6fa')).join('') +
      ell(cx, cy + r * 0.2, r * 0.7, r * 0.1, '#c8d0e0');
  }
  function raindrop(cx, cy, r) {
    const q = Q(cx, cy, r);
    const d = `M${q(0, -0.95)} C${q(0, -0.95)} ${q(0.66, -0.12)} ${q(0.66, 0.3)} A${fmt(r * 0.66)} ${fmt(r * 0.66)} 0 0 1 ${q(-0.66, 0.3)} C${q(-0.66, -0.12)} ${q(0, -0.95)} ${q(0, -0.95)} Z`;
    return shape(d, '#6fc8ff', lw(r)) + ell(cx - r * 0.25, cy + r * 0.25, r * 0.12, r * 0.24, '#ffffff', 0, 20, 'opacity="0.8"');
  }
  function windBar(cx, cy, big) {
    const [w, h] = barBox(big);
    const x0 = cx - w / 2;
    const d1 = `M${fmt(x0)} ${fmt(cy - h * 0.25)} H${fmt(cx + w * 0.3)} A${fmt(h * 0.3)} ${fmt(h * 0.3)} 0 1 0 ${fmt(cx + w * 0.3)} ${fmt(cy - h * 0.85)}`;
    const d2 = `M${fmt(x0 + w * 0.15)} ${fmt(cy + h * 0.3)} H${fmt(cx + w * 0.42)} A${fmt(h * 0.28)} ${fmt(h * 0.28)} 0 1 1 ${fmt(cx + w * 0.42)} ${fmt(cy + h * 0.86)}`;
    const t = big ? 11 : 8;
    return stroke(d1, INK, t + 7) + stroke(d2, INK, t + 7) + stroke(d1, '#f4f8ff', t) + stroke(d2, '#f4f8ff', t);
  }
  function tornado() {
    let s = '';
    const rings = [[70, 74, 30], [92, 62, 24], [114, 50, 20], [136, 40, 16], [158, 30, 12], [180, 22, 10], [200, 16, 8]];
    rings.forEach(([y, rx, ry], i) => {
      const x = 128 + Math.sin(i * 0.9) * 10;
      s += ell(x, y, rx, ry * 0.55, i % 2 ? '#c8d0e0' : '#e8ecf4', 6);
    });
    return s + stroke('M128 210 L134 226', INK, 8) + rect(52, 150, 12, 12, 2, '#8a5a2a', 3) + rect(196, 104, 10, 10, 2, '#5cbf4a', 3) +
      ell(186, 180, 9, 5, '#5cbf4a', 3, 30);
  }
  function windsock() {
    const sock = 'M86 64 L206 82 L206 118 L86 140 Z';
    let stripes = '';
    for (const x of [116, 146, 176]) stripes += rect(x, 60, 15, 90, 0, '#ffffff');
    return rect(70, 50, 14, 176, 6, '#a9b2c8', 6) + circ(77, 48, 9, '#e8344e', 5) + fill(sock, '#ff7a2a') + clip(nid('ws'), sock, stripes) + ink(sock, 8);
  }

  const weather = {
    name: 'Wild Weather', rarity: 'rare',
    tiers: { general: ['#e8541c', '#7a1a08'], field: ['#4f8fe6', '#13306a'], company: ['#7f6ad6', '#2a1a6a'], enlisted: ['#3fb8c0', '#0f4a52'],
      spy: ['#3a3550', '#0d0b16'], flag: ['#f4f8ff', '#c8d8f0'], unknown: UNK },
    medal: (t) => c.cloudMedal(t[0], t[1]), area: { s: 0.86, dx: 0, dy: 0 },
    general: sunMark, field: stormCloud, company: raindrop, enlisted: windBar,
    spy: tornado, flag: windsock, mystery: () => mysteryMark(GOLD),
  };

  // --- 8-Bit Quest ---------------------------------------------------------------------------------

  const STAR5 = starPoints(0, 0, 0.98, 5, 0.46, -90);
  const pxStar = (cx, cy, r) => pixelize(cx, cy, r, 9, (x, y) => (inPoly(x, y, STAR5) ? (x + y < -0.25 ? '#fff3b8' : (x + y > 0.5 ? '#ef9f0f' : '#ffd23f')) : null));
  const pxHeart = (cx, cy, r) => pixelize(cx, cy, r, 9, (x, y) => {
    const X = x * 1.25;
    const Y = -(y * 1.25) + 0.15;
    const f = (X * X + Y * Y - 1) ** 3 - X * X * Y * Y * Y;
    return f <= 0 ? (x < -0.2 && y < -0.2 ? '#ffb3c8' : '#ff3d6e') : null;
  });
  const pxCoin = (cx, cy, r) => pixelize(cx, cy, r, 9, (x, y) => {
    const d = Math.hypot(x, y * 0.92);
    if (d > 0.86) return null;
    if (Math.abs(x) < 0.12 && Math.abs(y) < 0.45) return '#ef9f0f';
    return x < -0.35 && y < -0.1 ? '#fff3b8' : (d > 0.62 ? '#ef9f0f' : '#ffd23f');
  });
  function healthBar(cx, cy, big) {
    const [w, h] = barBox(big);
    const n = 5;
    const pad = 5;
    const cw = (w - pad * 2 - (n - 1) * 3) / n;
    let s = rect(cx - w / 2, cy - h / 2, w, h, 0, '#2a2236', 0);
    for (let i = 0; i < n; i++) {
      s += rect(cx - w / 2 + pad + i * (cw + 3), cy - h / 2 + pad, cw, h - pad * 2, 0, i < 4 ? '#3ddc84' : '#5a566e') +
        rect(cx - w / 2 + pad + i * (cw + 3), cy - h / 2 + pad, cw, (h - pad * 2) * 0.3, 0, i < 4 ? '#a8ffcf' : '#6a667e');
    }
    return s + rect(cx - w / 2, cy - h / 2, w, h, 0, 'none', 6);
  }
  const pxBomb = () => pixelize(128, 136, 92, 14, (x, y) => {
    const d = Math.hypot(x + 0.05, y - 0.15);
    if (d < 0.72) return x < -0.3 && y < -0.05 ? '#8a849c' : '#2a2236';
    if (x > -0.2 && x < 0.1 && y > -0.78 && y < -0.5) return '#6a667e';
    if (Math.hypot(x - 0.32, y + 0.82) < 0.16) return '#ffd23f';
    if (Math.hypot(x - 0.32, y + 0.82) < 0.28) return '#ff8a1f';
    if (y > -0.72 && y < -0.58 && x > 0.05 && x < 0.3) return '#c8925a';
    return null;
  });
  const pxFlag = () => pixelize(128, 128, 96, 12, (x, y) => {
    if (x > -0.75 && x < -0.55 && y > -0.85 && y < 0.95) return '#c8ccd8';
    if (y > 0.78 && x > -0.95 && x < -0.35) return '#5cbf4a';
    if (x >= -0.55 && x < 0.75 && y > -0.85 && y < 0.05) {
      const i = Math.floor((x + 0.55) / 0.3255);
      const j = Math.floor((y + 0.85) / 0.3);
      return (i + j) % 2 ? '#2a2236' : '#ffffff';
    }
    return null;
  });

  const pixel = {
    name: '8-Bit Quest', rarity: 'rare',
    tiers: { general: ['#7b4fd0', '#4a2a90'], field: ['#2bb3c0', '#167a86'], company: ['#3d6bd6', '#22408a'], enlisted: ['#e86a2a', '#a8400e'],
      spy: ['#5a566e', '#3a3550'], flag: ['#cfe8ff', '#8ab0d8'], unknown: ['#8b84a8', '#5a5478'] },
    medal: (t) => c.pixelMedal(t[0], t[1]), area: { s: 0.92, dx: 0, dy: 0 },
    general: pxStar, field: pxHeart, company: pxCoin, enlisted: healthBar,
    spy: pxBomb, flag: pxFlag, mystery: () => mysteryMark(GOLD),
  };

  // --- Retro Sunset --------------------------------------------------------------------------------

  function sunsetSun(cx, cy, r) {
    const id = nid('ss');
    const disc = ellPath(cx, cy, r * 0.82, r * 0.82);
    let gaps = '';
    for (const [y, h] of [[0.12, 0.08], [0.32, 0.1], [0.54, 0.12]]) gaps += rect(cx - r, cy + y * r, r * 2, h * r, 0, '#2a0e48');
    return `<defs>${lin(id, [[0, '#ffe14d'], [0.55, '#ff8a3a'], [1, '#ff3fa0']])}</defs>` + fill(disc, `url(#${id})`) + clip(nid('sc'), disc, gaps) +
      ink(disc, lw(r) * 0.8);
  }
  function palm(cx, cy, r) {
    const q = Q(cx, cy, r);
    const trunk = `M${q(-0.08, 0.95)} C${q(0.1, 0.4)} ${q(0.0, -0.1)} ${q(0.12, -0.42)}`;
    let fronds = '';
    for (const [a, len] of [[-160, 0.62], [-20, 0.62], [-125, 0.5], [-55, 0.5], [-90, 0.42]]) {
      const [x, y] = polar(cx + r * 0.12, cy - r * 0.42, r * len * 0.62, a);
      fronds += ell(x, y + r * Math.abs(Math.cos((a * Math.PI) / 180)) * 0.12, r * len * 0.62, r * 0.17, '#ff4fa8', lw(r) * 0.5, a + (a < -90 ? -14 : 14));
    }
    return stroke(trunk, INK, r * 0.3) + stroke(trunk, '#c89aff', r * 0.16) + fronds + circ(cx + r * 0.12, cy - r * 0.42, r * 0.12, '#8a4ad6', lw(r) * 0.3);
  }
  function cassette(cx, cy, r) {
    const w = r * 1.8;
    const h = r * 1.2;
    return rect(cx - w / 2, cy - h / 2, w, h, r * 0.12, '#3ad6ff', lw(r) * 0.8) + rect(cx - w * 0.4, cy - h * 0.36, w * 0.8, h * 0.4, r * 0.06, '#fff6e4', lw(r) * 0.4) +
      circ(cx - w * 0.2, cy - h * 0.16, r * 0.15, '#2a2236') + circ(cx + w * 0.2, cy - h * 0.16, r * 0.15, '#2a2236') +
      rect(cx - w * 0.3, cy + h * 0.14, w * 0.6, h * 0.26, r * 0.05, '#ff4fa8', lw(r) * 0.4);
  }
  function neonStripeBar(cx, cy, big) {
    const [w, h] = barBox(big);
    let s = rect(cx - w / 2, cy - h / 2, w, h, h / 2, '#2a0e48', 7);
    const cols = ['#ffe14d', '#ff4fa8', '#3ad6ff'];
    cols.forEach((col, i) => { s += rect(cx - w / 2 + h * 0.5, cy - h / 2 + h * (0.2 + i * 0.22), w - h, h * 0.13, h * 0.06, col); });
    return s;
  }
  function aviators() {
    const id = nid('av');
    const lens = (x) => `M${x - 46} 104 H${x + 46} C${x + 50} 140 ${x + 30} 168 ${x} 168 C${x - 30} 168 ${x - 50} 140 ${x - 46} 104 Z`;
    return `<defs>${lin(id, [[0, '#ff4fa8'], [0.5, '#ff8a3a'], [1, '#ffe14d']])}</defs>` +
      stroke('M30 110 L40 100 H216 L226 110', INK, 12) + stroke('M30 110 L40 100 H216 L226 110', '#ffcf3f', 6) +
      shape(lens(80), `url(#${id})`, 8) + shape(lens(176), `url(#${id})`, 8) + stroke('M126 110 Q128 100 130 110', INK, 6) +
      stroke('M56 116 L84 148 M152 116 L180 148', '#ffffff', 6, 'opacity="0.6"');
  }
  function rollerSkate() {
    const boot = 'M70 60 H128 C134 60 138 66 138 72 V118 C164 120 196 130 206 150 C210 160 204 170 194 170 H72 C64 170 60 164 60 156 V70 C60 64 64 60 70 60 Z';
    return shape(boot, '#ff4fa8', 9) + rect(60, 150, 150, 22, 8, '#ffffff', 7) + stroke('M80 84 H120 M80 102 H120 M80 120 H128', '#ffffff', 5) +
      circ(88, 196, 20, '#3ad6ff', 7) + circ(176, 196, 20, '#3ad6ff', 7) + circ(88, 196, 7, '#ffffff', 3) + circ(176, 196, 7, '#ffffff', 3) +
      fill('M196 168 L214 162 L214 176 Z', '#ffe14d') + ink('M196 168 L214 162 L214 176 Z', 5);
  }

  const retro = {
    name: 'Retro Sunset', rarity: 'epic',
    tiers: { general: ['#ffb020', '#ffb020'], field: ['#ff4fa8', '#ff4fa8'], company: ['#3ad6ff', '#3ad6ff'], enlisted: ['#7cff4f', '#7cff4f'],
      spy: ['#b26bff', '#b26bff'], flag: ['#ffffff', '#ffffff'], unknown: ['#cfcadf', '#cfcadf'] },
    medal: (t) => c.retroMedal(t[0]), area: { s: 0.88, dx: 0, dy: 0 },
    general: sunsetSun, field: palm, company: cassette, enlisted: neonStripeBar,
    spy: aviators, flag: rollerSkate, mystery: () => mysteryMark({ light: '#ffd6f0', mid: '#ff4fa8', dark: '#b8287a' }),
  };

  // --- Clockwork -----------------------------------------------------------------------------------

  function pocketWatch(cx, cy, r) {
    const w = lw(r);
    let ticks = '';
    for (let i = 0; i < 12; i++) {
      const [x0, y0] = polar(cx, cy + r * 0.12, r * 0.5, i * 30);
      const [x1, y1] = polar(cx, cy + r * 0.12, r * 0.6, i * 30);
      ticks += stroke(`M${fmt(x0)} ${fmt(y0)} L${fmt(x1)} ${fmt(y1)}`, INK, Math.max(1.5, r * 0.05));
    }
    return circ(cx, cy - r * 0.78, r * 0.16, '#ffcf3f', w * 0.5) + rect(cx - r * 0.1, cy - r * 0.72, r * 0.2, r * 0.16, 2, '#ef9f0f', w * 0.4) +
      circ(cx, cy + r * 0.12, r * 0.8, '#ffcf3f', w) + circ(cx, cy + r * 0.12, r * 0.64, '#fff6e4', w * 0.5) + ticks +
      stroke(`M${fmt(cx)} ${fmt(cy + r * 0.12)} L${fmt(cx)} ${fmt(cy - r * 0.32)} M${fmt(cx)} ${fmt(cy + r * 0.12)} L${fmt(cx + r * 0.3)} ${fmt(cy + r * 0.22)}`, INK, Math.max(2.5, r * 0.08)) +
      circ(cx, cy + r * 0.12, r * 0.07, INK);
  }
  function topHat(cx, cy, r) {
    const w = lw(r);
    return ell(cx, cy + r * 0.62, r * 0.98, r * 0.24, '#2a2236', w * 0.8) + rect(cx - r * 0.6, cy - r * 0.82, r * 1.2, r * 1.44, r * 0.08, '#3a3550', w * 0.8) +
      rect(cx - r * 0.6, cy + r * 0.2, r * 1.2, r * 0.26, 0, '#a8323a', w * 0.5) +
      circ(cx - r * 0.24, cy + r * 0.33, r * 0.22, '#ffcf3f', w * 0.5) + circ(cx + r * 0.24, cy + r * 0.33, r * 0.22, '#ffcf3f', w * 0.5) +
      circ(cx - r * 0.24, cy + r * 0.33, r * 0.12, '#9fd8ff') + circ(cx + r * 0.24, cy + r * 0.33, r * 0.12, '#9fd8ff');
  }
  function ornateKey(cx, cy, r) {
    const w = lw(r);
    const g = `<g transform="rotate(-40 ${fmt(cx)} ${fmt(cy)})">`;
    const bow = circ(cx - r * 0.98, cy, r * 0.14, '#ffcf3f', w * 0.5) + circ(cx - r * 0.56, cy - r * 0.42, r * 0.13, '#ffcf3f', w * 0.5) +
      circ(cx - r * 0.56, cy + r * 0.42, r * 0.13, '#ffcf3f', w * 0.5) + circ(cx - r * 0.56, cy, r * 0.42, '#ffcf3f', w * 0.8) + circ(cx - r * 0.56, cy, r * 0.17, '#7a4a14', w * 0.5);
    const shaft = rect(cx - r * 0.2, cy - r * 0.14, r * 1.16, r * 0.28, r * 0.08, '#ffcf3f', w * 0.7);
    const bit = rect(cx + r * 0.5, cy + r * 0.08, r * 0.2, r * 0.42, 2, '#ffcf3f', w * 0.6) + rect(cx + r * 0.76, cy + r * 0.08, r * 0.18, r * 0.3, 2, '#ffcf3f', w * 0.6);
    return g + bit + shaft + bow + '</g>';
  }
  function pipeBar(cx, cy, big) {
    const [w, h] = barBox(big);
    const ph = h * 0.6;
    return rect(cx - w / 2, cy - ph / 2, w, ph, ph * 0.2, '#c87a3a', 6) + rect(cx - w / 2 + 6, cy - ph / 2 + 3, w - 12, ph * 0.22, 2, '#ffb878') +
      rect(cx - w / 2, cy - h / 2, h * 0.38, h, 3, '#a8643a', 5) + rect(cx + w / 2 - h * 0.38, cy - h / 2, h * 0.38, h, 3, '#a8643a', 5) +
      circ(cx, cy, h * 0.42, 'none', 0, `stroke="${INK}" stroke-width="10"`) + circ(cx, cy, h * 0.42, 'none', 0, 'stroke="#e8344e" stroke-width="5"') +
      circ(cx, cy, h * 0.12, '#ffcf3f', 3);
  }
  function monocle() {
    const stache = 'M58 196 C78 168 108 172 128 186 C148 172 178 168 198 196 C178 188 158 192 128 200 C98 192 78 188 58 196 Z';
    return stroke('M178 128 C200 160 196 196 214 226', '#ffcf3f', 4) + circ(138, 104, 54, '#bfefff', 10) +
      circ(138, 104, 54, 'none', 0, 'stroke="#ffcf3f" stroke-width="5"') + stroke('M108 82 Q124 64 146 64', '#ffffff', 7, 'opacity="0.8"') +
      shape(stache, '#5a3a2a', 8);
  }
  function airship() {
    return rect(108, 160, 46, 26, 6, '#8a5a3a', 6) + stroke('M114 160 L104 138 M148 160 L158 138', INK, 4) +
      fill('M40 88 L18 60 L58 74 Z', '#a8323a') + fill('M40 128 L18 156 L58 142 Z', '#a8323a') + ink('M40 88 L18 60 L58 74 Z', 6) + ink('M40 128 L18 156 L58 142 Z', 6) +
      ell(128, 108, 96, 42, '#c8942a', 9) + stroke('M44 108 H212', '#a8742a', 5) + stroke('M86 72 C80 96 80 120 86 144 M128 66 V150 M170 72 C176 96 176 120 170 144', '#a8742a', 4) +
      ell(100, 90, 40, 10, '#ffe0a0', 0, -6, 'opacity="0.6"') + circ(224, 108, 8, '#8a8698', 4) + stroke('M224 94 V122', INK, 6);
  }

  const steam = {
    name: 'Clockwork', rarity: 'legendary',
    tiers: { general: ['#3a6a8a', '#12304c'], field: ['#a8323a', '#4a0f14'], company: ['#3a7a4a', '#123a1a'], enlisted: ['#7a5aa8', '#2a1a4a'],
      spy: ['#3a3540', '#0f0d12'], flag: ['#f4ead8', '#d8c4a0'], unknown: UNK },
    medal: (t) => c.brassMedal(t[0], t[1]), area: { s: 0.84, dx: 0, dy: 0 },
    general: pocketWatch, field: topHat, company: ornateKey, enlisted: pipeBar,
    spy: monocle, flag: airship, mystery: () => mysteryMark(GOLD),
  };

  // --- Olympus -------------------------------------------------------------------------------------

  function laurel(cx, cy, r) {
    let s = '';
    for (const side of [-1, 1]) {
      for (let i = 0; i < 5; i++) {
        const a = 110 + i * 28;
        const [x, y] = polar(cx, cy, r * 0.68, side < 0 ? a : 180 - a);
        s += ell(x, y, r * 0.17, r * 0.32, i % 2 ? '#ffd23f' : '#ffe680', lw(r) * 0.45, (side < 0 ? a : 180 - a) + 70 * side);
      }
    }
    return s + circ(cx, cy + r * 0.72, r * 0.12, '#ef9f0f', lw(r) * 0.4);
  }
  function ionicColumn(cx, cy, r) {
    const w = lw(r) * 0.7;
    let flutes = '';
    for (const x of [-0.2, 0, 0.2]) flutes += stroke(`M${fmt(cx + x * r)} ${fmt(cy - r * 0.42)} V${fmt(cy + r * 0.62)}`, '#c8c0d8', Math.max(2, r * 0.06));
    return rect(cx - r * 0.42, cy - r * 0.5, r * 0.84, r * 1.2, 0, '#f4f0e8', w) + flutes +
      rect(cx - r * 0.72, cy - r * 0.74, r * 1.44, r * 0.26, r * 0.08, '#f4f0e8', w) + circ(cx - r * 0.7, cy - r * 0.56, r * 0.2, '#f4f0e8', w) +
      circ(cx + r * 0.7, cy - r * 0.56, r * 0.2, '#f4f0e8', w) + circ(cx - r * 0.7, cy - r * 0.56, r * 0.07, INK) + circ(cx + r * 0.7, cy - r * 0.56, r * 0.07, INK) +
      rect(cx - r * 0.62, cy + r * 0.68, r * 1.24, r * 0.26, r * 0.06, '#f4f0e8', w);
  }
  function amphora(cx, cy, r) {
    const q = Q(cx, cy, r);
    const d = `M${q(-0.22, -0.9)} H${fmt(cx + r * 0.22)} L${q(0.16, -0.6)} C${q(0.7, -0.4)} ${q(0.72, 0.4)} ${q(0.22, 0.78)} L${q(0.3, 0.95)} H${fmt(cx - r * 0.3)} ` +
      `L${q(-0.22, 0.78)} C${q(-0.72, 0.4)} ${q(-0.7, -0.4)} ${q(-0.16, -0.6)} Z`;
    return stroke(`M${q(-0.16, -0.66)} C${q(-0.66, -0.7)} ${q(-0.66, -0.2)} ${q(-0.45, -0.2)}`, INK, r * 0.2) + stroke(`M${q(0.16, -0.66)} C${q(0.66, -0.7)} ${q(0.66, -0.2)} ${q(0.45, -0.2)}`, INK, r * 0.2) +
      stroke(`M${q(-0.16, -0.66)} C${q(-0.66, -0.7)} ${q(-0.66, -0.2)} ${q(-0.45, -0.2)}`, '#e07a48', r * 0.09) + stroke(`M${q(0.16, -0.66)} C${q(0.66, -0.7)} ${q(0.66, -0.2)} ${q(0.45, -0.2)}`, '#e07a48', r * 0.09) +
      fill(d, '#e07a48') + clip(nid('am'), d, rect(cx - r, cy - r * 0.12, r * 2, r * 0.3, 0, '#2a2236') + rect(cx - r, cy + r * 0.32, r * 2, r * 0.08, 0, '#2a2236')) + ink(d, lw(r) * 0.8);
  }
  function meanderBar(cx, cy, big) {
    const [w, h] = barBox(big);
    let s = rect(cx - w / 2, cy - h / 2, w, h, 4, '#ffcf3f', 0);
    const u = h * 0.8;
    const y0 = cy + h * 0.32;
    for (let x = cx - w / 2 + 4; x < cx + w / 2 - u; x += u) {
      s += stroke(`M${fmt(x)} ${fmt(y0)} V${fmt(cy - h * 0.3)} H${fmt(x + u * 0.8)} V${fmt(cy + h * 0.1)} H${fmt(x + u * 0.35)} V${fmt(cy - h * 0.06)}`, '#7a4a14', Math.max(2.5, h * 0.09));
    }
    return s + stroke(`M${fmt(cx - w / 2 + 2)} ${fmt(y0)} H${fmt(cx + w / 2 - 2)}`, '#7a4a14', Math.max(2.5, h * 0.09)) + rect(cx - w / 2, cy - h / 2, w, h, 4, 'none', 7);
  }
  function owl() {
    return ell(128, 140, 66, 80, '#a8744a', 9) + ell(128, 158, 40, 52, '#e8d0a8', 0) + stroke('M108 150 l6 6 l6 -6 M128 162 l6 6 l6 -6 M108 174 l6 6 l6 -6 M140 150 l6 6 l6 -6', '#a8744a', 3) +
      fill('M70 76 L80 46 L100 70 Z', '#a8744a') + fill('M186 76 L176 46 L156 70 Z', '#a8744a') + ink('M70 76 L80 46 L100 70 Z', 6) + ink('M186 76 L176 46 L156 70 Z', 6) +
      circ(100, 104, 26, '#ffffff', 7) + circ(156, 104, 26, '#ffffff', 7) + circ(100, 106, 15, '#ffcf3f') + circ(156, 106, 15, '#ffcf3f') +
      circ(100, 106, 8, INK) + circ(156, 106, 8, INK) + circ(97, 102, 3, '#ffffff') + circ(153, 102, 3, '#ffffff') +
      shape('M120 124 L136 124 L128 140 Z', '#ff9a2e', 5) + ell(70, 150, 16, 36, '#8a5a3a', 6, 15) + ell(186, 150, 16, 36, '#8a5a3a', 6, -15) +
      stroke('M106 214 V226 M150 214 V226', '#ff9a2e', 8);
  }
  function lyre() {
    const arms = 'M78 214 C50 160 54 100 74 64 C80 52 96 52 98 66 C102 88 92 110 96 150 M178 214 C206 160 202 100 182 64 C176 52 160 52 158 66 C154 88 164 110 160 150';
    return stroke(arms, INK, 22) + stroke(arms, '#ffcf3f', 12) + rect(70, 200, 116, 22, 8, '#ef9f0f', 7) + rect(80, 84, 96, 16, 6, '#ef9f0f', 6) +
      stroke('M104 100 V200 M120 100 V200 M136 100 V200 M152 100 V200', '#fff3b8', 3);
  }

  const olympus = {
    name: 'Olympus', rarity: 'epic',
    tiers: { general: ['#3a62b0', '#13306a'], field: ['#d2603a', '#6a2410'], company: ['#2ea38f', '#0e4a40'], enlisted: ['#7a4fb0', '#2c1458'],
      spy: ['#4a3f5a', '#16121c'], flag: ['#fff6e4', '#ecd8a8'], unknown: UNK },
    medal: (t) => c.marbleMedal(t[0], t[1]), area: { s: 0.88, dx: 0, dy: 0 },
    general: laurel, field: ionicColumn, company: amphora, enlisted: meanderBar,
    spy: owl, flag: lyre, mystery: () => mysteryMark(GOLD),
  };

  // --- Outbreak ------------------------------------------------------------------------------------

  function brain(cx, cy, r) {
    const q = Q(cx, cy, r);
    const d = `M${q(0, -0.72)} C${q(0.5, -0.92)} ${q(0.98, -0.5)} ${q(0.88, 0.0)} C${q(1.0, 0.5)} ${q(0.5, 0.82)} ${q(0.0, 0.62)} ` +
      `C${q(-0.5, 0.82)} ${q(-1.0, 0.5)} ${q(-0.88, 0.0)} C${q(-0.98, -0.5)} ${q(-0.5, -0.92)} ${q(0, -0.72)} Z`;
    const folds = `M${q(0, -0.7)} V${q(0, 0.6).split(' ')[1]} M${q(-0.62, -0.3)} q${fmt(r * 0.2)} ${fmt(r * 0.18)} ${fmt(r * 0.4)} 0 M${q(-0.7, 0.2)} q${fmt(r * 0.22)} ${fmt(-r * 0.2)} ${fmt(r * 0.44)} 0 ` +
      `M${q(0.62, -0.3)} q${fmt(-r * 0.2)} ${fmt(r * 0.18)} ${fmt(-r * 0.4)} 0 M${q(0.7, 0.2)} q${fmt(-r * 0.22)} ${fmt(-r * 0.2)} ${fmt(-r * 0.44)} 0`;
    return shape(d, '#ff9ec0', lw(r)) + stroke(folds, '#c8507a', Math.max(2.5, r * 0.08));
  }
  function trefoil(cx, cy, r) {
    let s = circ(cx, cy, r * 0.96, '#ffd23f', lw(r) * 0.8);
    for (const a of [-90, 30, 150]) {
      const a0 = a - 30;
      const a1 = a + 30;
      const d = `M${polar(cx, cy, r * 0.28, a0).map(fmt).join(' ')} L${polar(cx, cy, r * 0.82, a0).map(fmt).join(' ')} ` +
        `A${fmt(r * 0.82)} ${fmt(r * 0.82)} 0 0 1 ${polar(cx, cy, r * 0.82, a1).map(fmt).join(' ')} L${polar(cx, cy, r * 0.28, a1).map(fmt).join(' ')} ` +
        `A${fmt(r * 0.28)} ${fmt(r * 0.28)} 0 0 0 ${polar(cx, cy, r * 0.28, a0).map(fmt).join(' ')} Z`;
      s += fill(d, '#2a2236');
    }
    return s + circ(cx, cy, r * 0.16, '#2a2236');
  }
  function eyeball(cx, cy, r) {
    const veins = `M${fmt(cx - r * 0.8)} ${fmt(cy - r * 0.1)} q${fmt(r * 0.2)} ${fmt(-r * 0.1)} ${fmt(r * 0.35)} 0 M${fmt(cx + r * 0.78)} ${fmt(cy + r * 0.2)} q${fmt(-r * 0.2)} ${fmt(r * 0.06)} ${fmt(-r * 0.32)} ${fmt(-r * 0.04)} ` +
      `M${fmt(cx - r * 0.3)} ${fmt(cy + r * 0.76)} q${fmt(0)} ${fmt(-r * 0.2)} ${fmt(r * 0.06)} ${fmt(-r * 0.32)}`;
    return circ(cx, cy, r * 0.86, '#fff6f0', lw(r)) + stroke(veins, '#e8344e', Math.max(1.8, r * 0.05)) + circ(cx + r * 0.08, cy - r * 0.04, r * 0.42, '#5cbf4a', lw(r) * 0.4) +
      circ(cx + r * 0.08, cy - r * 0.04, r * 0.2, '#1d1736') + circ(cx - r * 0.06, cy - r * 0.18, r * 0.08, '#ffffff');
  }
  function cautionBar(cx, cy, big) {
    return stripedBar(cx, cy, big, '#ffd23f', '#2a2236', big ? 24 : 20);
  }
  function zombieHand() {
    const hand = 'M86 186 L84 124 C84 116 96 114 98 124 L100 150 L100 86 C100 76 114 76 114 86 L116 140 L118 72 C118 62 132 62 132 72 L134 140 L136 82 C136 72 150 72 150 82 L152 148 L160 120 C164 110 178 114 174 126 L164 172 C160 186 156 196 150 200 Z';
    return shape(hand, '#9be15d', 8) + stroke('M108 168 Q118 160 128 170', '#5a8a2a', 4) + rect(76, 186, 86, 20, 4, '#5a7a9a', 7) +
      shape('M30 212 C60 186 96 190 128 200 C162 190 196 186 226 212 Z', '#8a5a3a', 8) + circ(70, 204, 5, '#5a3a1a') + circ(186, 206, 4, '#5a3a1a');
  }
  function warningSign() {
    const tri = 'M128 44 L210 176 H46 Z';
    return rect(121, 160, 14, 66, 4, '#a9b2c8', 6) + shape(tri, '#ffd23f', 10) + `<path d="M128 66 L192 168 H64 Z" fill="none" stroke="${INK}" stroke-width="4"/>` +
      rect(120, 92, 16, 46, 7, INK) + circ(128, 152, 9, INK);
  }

  const outbreak = {
    name: 'Outbreak', rarity: 'rare',
    tiers: { general: ['#6a9a2a', '#1f3a0a'], field: ['#4a4a5a', '#16161e'], company: ['#4a6aa8', '#13254a'], enlisted: ['#8a4a3a', '#3a1a10'],
      spy: ['#3a2f2a', '#0f0a08'], flag: ['#e8e0c8', '#a89a7a'], unknown: UNK },
    medal: (t) => c.dripMedal(t[0], t[1]), area: { s: 0.86, dx: 0, dy: 6 },
    general: brain, field: trefoil, company: eyeball, enlisted: cautionBar,
    spy: zombieHand, flag: warningSign, mystery: () => mysteryMark({ light: '#e8ff9a', mid: '#8adc3a', dark: '#3a8a1f' }),
  };

  return { pinoy, pasko, chess, cards, bugs, weather, pixel, retro, steam, olympus, outbreak };
};
