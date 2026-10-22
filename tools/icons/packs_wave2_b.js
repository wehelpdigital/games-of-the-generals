// Icon packs, second set (part B): Pet Pals, Ice Age, Volcano Island, Sweethearts, Lucky Lanterns,
// Harvest Time, Fruit Basket, Toy Chest, Street Art, Crown Jewels. See more_icon_packs.js.

module.exports = function packsB(c) {
  const { fmt, P, fill, ink, shape, stroke, circ, ell, rect, polar, lw, starPoints, faceted, mysteryMark, pennant, INK, GOLD, SILVER,
    Q, PN, ellPath, under, clip, lin, nid, heartPath, stripedBar, barBox, UNK } = c;

  // --- Pet Pals ------------------------------------------------------------------------------------

  function catFace(cx, cy, r) {
    const w = lw(r) * 0.8;
    const ears = P([[cx - r * 0.78, cy - r * 0.2], [cx - r * 0.6, cy - r * 0.95], [cx - r * 0.18, cy - r * 0.6]]) + ' ' +
      P([[cx + r * 0.78, cy - r * 0.2], [cx + r * 0.6, cy - r * 0.95], [cx + r * 0.18, cy - r * 0.6]]);
    return shape(ears, '#ffa64a', w) + fill(P([[cx - r * 0.62, cy - r * 0.38], [cx - r * 0.56, cy - r * 0.76], [cx - r * 0.34, cy - r * 0.56]]), '#ffc2d8') +
      fill(P([[cx + r * 0.62, cy - r * 0.38], [cx + r * 0.56, cy - r * 0.76], [cx + r * 0.34, cy - r * 0.56]]), '#ffc2d8') +
      ell(cx, cy + r * 0.1, r * 0.82, r * 0.7, '#ffa64a', w) +
      stroke(`M${fmt(cx)} ${fmt(cy - r * 0.58)} V${fmt(cy - r * 0.36)} M${fmt(cx - r * 0.2)} ${fmt(cy - r * 0.55)} V${fmt(cy - r * 0.4)} M${fmt(cx + r * 0.2)} ${fmt(cy - r * 0.55)} V${fmt(cy - r * 0.4)}`, '#d8742a', Math.max(2, r * 0.07)) +
      ell(cx - r * 0.3, cy + r * 0.02, r * 0.1, r * 0.16, INK) + ell(cx + r * 0.3, cy + r * 0.02, r * 0.1, r * 0.16, INK) +
      fill(P([[cx - r * 0.1, cy + r * 0.22], [cx + r * 0.1, cy + r * 0.22], [cx, cy + r * 0.34]]), '#ff6f9f') +
      stroke(`M${fmt(cx)} ${fmt(cy + r * 0.34)} q${fmt(-r * 0.12)} ${fmt(r * 0.14)} ${fmt(-r * 0.22)} ${fmt(r * 0.04)} M${fmt(cx)} ${fmt(cy + r * 0.34)} q${fmt(r * 0.12)} ${fmt(r * 0.14)} ${fmt(r * 0.22)} ${fmt(r * 0.04)}`, INK, Math.max(1.8, r * 0.05)) +
      stroke(`M${fmt(cx - r * 0.42)} ${fmt(cy + r * 0.26)} H${fmt(cx - r * 0.98)} M${fmt(cx + r * 0.42)} ${fmt(cy + r * 0.26)} H${fmt(cx + r * 0.98)}`, INK, Math.max(1.5, r * 0.04));
  }
  function dogFace(cx, cy, r) {
    const w = lw(r) * 0.8;
    return ell(cx - r * 0.72, cy + r * 0.05, r * 0.24, r * 0.52, '#8a5a3a', w, 18) + ell(cx + r * 0.72, cy + r * 0.05, r * 0.24, r * 0.52, '#8a5a3a', w, -18) +
      ell(cx, cy, r * 0.7, r * 0.72, '#e0b070', w) + ell(cx, cy + r * 0.34, r * 0.4, r * 0.3, '#fff0d8') +
      ell(cx + r * 0.32, cy - r * 0.24, r * 0.2, r * 0.16, '#8a5a3a') +
      circ(cx - r * 0.26, cy - r * 0.12, r * 0.09, INK) + circ(cx + r * 0.26, cy - r * 0.12, r * 0.09, INK) +
      ell(cx, cy + r * 0.2, r * 0.14, r * 0.1, INK) + stroke(`M${fmt(cx)} ${fmt(cy + r * 0.3)} V${fmt(cy + r * 0.44)}`, INK, Math.max(1.8, r * 0.05)) +
      ell(cx + r * 0.06, cy + r * 0.56, r * 0.1, r * 0.14, '#ff6f9f', Math.max(1.5, r * 0.04));
  }
  function bunnyFace(cx, cy, r) {
    const w = lw(r) * 0.8;
    return ell(cx - r * 0.28, cy - r * 0.62, r * 0.17, r * 0.46, '#ffffff', w, -8) + ell(cx + r * 0.28, cy - r * 0.62, r * 0.17, r * 0.46, '#ffffff', w, 8) +
      ell(cx - r * 0.28, cy - r * 0.6, r * 0.07, r * 0.3, '#ffc2d8', 0, -8) + ell(cx + r * 0.28, cy - r * 0.6, r * 0.07, r * 0.3, '#ffc2d8', 0, 8) +
      ell(cx, cy + r * 0.22, r * 0.68, r * 0.58, '#ffffff', w) + circ(cx - r * 0.25, cy + r * 0.12, r * 0.08, INK) + circ(cx + r * 0.25, cy + r * 0.12, r * 0.08, INK) +
      ell(cx, cy + r * 0.3, r * 0.08, r * 0.06, '#ff6f9f') + ell(cx - r * 0.42, cy + r * 0.38, r * 0.12, r * 0.07, '#ffc2d8') + ell(cx + r * 0.42, cy + r * 0.38, r * 0.12, r * 0.07, '#ffc2d8');
  }
  function fishBone(cx, cy, big) {
    const [w, h] = barBox(big);
    const x0 = cx - w / 2;
    const x1 = cx + w / 2;
    let ribs = '';
    for (let i = 0; i < 5; i++) {
      const x = x0 + w * 0.3 + i * w * 0.1;
      ribs += `M${fmt(x)} ${fmt(cy - h * 0.42)} Q${fmt(x + 6)} ${fmt(cy)} ${fmt(x)} ${fmt(cy + h * 0.42)} `;
    }
    const spine = `M${fmt(x0 + w * 0.16)} ${fmt(cy)} H${fmt(x1 - w * 0.2)}`;
    const tail = P([[x0 + w * 0.18, cy], [x0, cy - h * 0.48], [x0 + 6, cy], [x0, cy + h * 0.48]]);
    const head = P([[x1 - w * 0.22, cy - h * 0.48], [x1, cy], [x1 - w * 0.22, cy + h * 0.48]]);
    return stroke(spine + ' ' + ribs, INK, big ? 12 : 9) + ink(tail, 6) + ink(head, 6) + fill(tail, '#ffffff') + fill(head, '#ffffff') +
      stroke(spine + ' ' + ribs, '#ffffff', big ? 6 : 4) + circ(x1 - w * 0.08, cy - h * 0.06, 3, INK);
  }
  function mouse() {
    return circ(78, 90, 38, '#a9b2c8', 8) + circ(178, 90, 38, '#a9b2c8', 8) + circ(78, 90, 22, '#ffc2d8') + circ(178, 90, 22, '#ffc2d8') +
      ell(128, 146, 66, 58, '#c8ccd8', 9) + circ(104, 136, 9, INK) + circ(152, 136, 9, INK) + circ(101, 133, 3, '#ffffff') + circ(149, 133, 3, '#ffffff') +
      circ(128, 168, 11, '#ff6f9f', 5) + stroke('M110 172 H64 M112 182 L70 194 M146 172 H192 M144 182 L186 194', INK, 4) +
      rect(36, 196, 184, 30, 8, '#c8925a', 8);
  }
  function pawPennant() {
    const paw = circ(134, 90, 11, '#ffffff', 4) + circ(118, 72, 5, '#ffffff', 3) + circ(130, 66, 5, '#ffffff', 3) + circ(143, 68, 5, '#ffffff', 3) + circ(152, 78, 5, '#ffffff', 3);
    return pennant('#ff6f9f', paw);
  }

  const pets = {
    name: 'Pet Pals', rarity: 'common',
    tiers: { general: ['#ff9ec7', '#c8507a'], field: ['#9dbcff', '#3d5fd6'], company: ['#ffcf3f', '#c08a08'], enlisted: ['#3fc5a0', '#0f6a50'],
      spy: ['#6a5680', '#221a2b'], flag: ['#fff6e4', '#f3d39f'], unknown: UNK },
    medal: (t) => c.pawMedal(t[0], t[1]), area: { s: 0.88, dx: 0, dy: 0 },
    general: catFace, field: dogFace, company: bunnyFace, enlisted: fishBone,
    spy: mouse, flag: pawPennant, mystery: () => mysteryMark(GOLD),
  };

  // --- Ice Age -------------------------------------------------------------------------------------

  function snowflakeMark(cx, cy, r) {
    let d = '';
    for (let i = 0; i < 6; i++) {
      const a = i * 60 - 90;
      const [x, y] = polar(cx, cy, r * 0.9, a);
      const [mx, my] = polar(cx, cy, r * 0.55, a);
      const [b1x, b1y] = polar(mx, my, r * 0.28, a - 45);
      const [b2x, b2y] = polar(mx, my, r * 0.28, a + 45);
      d += `M${fmt(cx)} ${fmt(cy)} L${fmt(x)} ${fmt(y)} M${fmt(mx)} ${fmt(my)} L${fmt(b1x)} ${fmt(b1y)} M${fmt(mx)} ${fmt(my)} L${fmt(b2x)} ${fmt(b2y)} `;
    }
    const t = Math.max(4, r * 0.16);
    return stroke(d, INK, t + lw(r) * 0.9) + stroke(d, '#ffffff', t) + circ(cx, cy, r * 0.18, '#bfefff', lw(r) * 0.4);
  }
  function snowman(cx, cy, r) {
    const w = lw(r) * 0.7;
    return circ(cx, cy + r * 0.42, r * 0.52, '#ffffff', w) + circ(cx, cy - r * 0.22, r * 0.38, '#ffffff', w) +
      rect(cx - r * 0.42, cy - r * 0.08, r * 0.84, r * 0.14, r * 0.06, '#e8344e', w * 0.5) +
      rect(cx - r * 0.26, cy - r * 0.98, r * 0.52, r * 0.42, 2, '#2a2236', w * 0.5) + rect(cx - r * 0.38, cy - r * 0.6, r * 0.76, r * 0.1, 2, '#2a2236', w * 0.5) +
      circ(cx - r * 0.13, cy - r * 0.28, r * 0.05, INK) + circ(cx + r * 0.13, cy - r * 0.28, r * 0.05, INK) +
      fill(P([[cx, cy - r * 0.2], [cx + r * 0.36, cy - r * 0.12], [cx, cy - r * 0.08]]), '#ff8a1f') +
      circ(cx, cy + r * 0.32, r * 0.05, INK) + circ(cx, cy + r * 0.52, r * 0.05, INK);
  }
  function mitten(cx, cy, r) {
    const q = Q(cx, cy, r);
    const d = `M${q(-0.42, 0.55)} L${q(-0.48, -0.25)} C${q(-0.5, -0.9)} ${q(0.42, -0.95)} ${q(0.42, -0.25)} L${q(0.42, -0.1)} C${q(0.62, -0.38)} ${q(0.92, -0.2)} ${q(0.7, 0.08)} L${q(0.42, 0.4)} L${q(0.42, 0.55)} Z`;
    return shape(d, '#e8344e', lw(r) * 0.8) + rect(cx - r * 0.52, cy + r * 0.48, r * 1.04, r * 0.36, r * 0.12, '#ffffff', lw(r) * 0.6) +
      stroke(`M${q(-0.2, -0.5)} l${fmt(r * 0.1)} ${fmt(r * 0.1)} l${fmt(r * 0.1)} ${fmt(-r * 0.1)} M${q(-0.2, -0.1)} l${fmt(r * 0.1)} ${fmt(r * 0.1)} l${fmt(r * 0.1)} ${fmt(-r * 0.1)}`, '#ffffff', Math.max(2, r * 0.06));
  }
  function iceBar(cx, cy, big) {
    const [w, h] = barBox(big);
    return rect(cx - w / 2, cy - h / 2, w, h, 6, '#bfefff', 7) + rect(cx - w / 2 + 8, cy - h / 2 + 5, w * 0.4, h * 0.2, 3, '#ffffff', 0) +
      stroke(`M${fmt(cx + w * 0.15)} ${fmt(cy - h * 0.3)} L${fmt(cx + w * 0.3)} ${fmt(cy + h * 0.3)} M${fmt(cx - w * 0.3)} ${fmt(cy + h * 0.28)} L${fmt(cx - w * 0.2)} ${fmt(cy)}`, '#ffffff', 3);
  }
  function penguin() {
    return ell(128, 140, 62, 82, '#2a2a3a', 9) + ell(128, 156, 40, 58, '#ffffff') + circ(108, 102, 9, '#ffffff') + circ(148, 102, 9, '#ffffff') +
      circ(110, 104, 5, INK) + circ(146, 104, 5, INK) + shape('M114 118 L142 118 L128 134 Z', '#ff9a2e', 5) +
      ell(62, 148, 12, 34, '#2a2a3a', 7, 20) + ell(194, 148, 12, 34, '#2a2a3a', 7, -20) + ell(106, 220, 20, 9, '#ff9a2e', 6) + ell(150, 220, 20, 9, '#ff9a2e', 6) +
      rect(70, 168, 116, 14, 6, '#3d8bff', 5);
  }
  function igloo() {
    const dome = 'M30 206 C30 120 82 72 128 72 C174 72 226 120 226 206 Z';
    const lines = 'M38 168 H218 M52 132 H204 M80 100 H176 M80 206 V168 M128 168 V132 M176 206 V168 M100 132 V100 M156 132 V100 M76 168 V132 M180 168 V132';
    return shape('M14 214 Q128 192 242 214 L242 228 H14 Z', '#ffffff', 7) + fill(dome, '#f4fbff') + clip(nid('ig'), dome, stroke(lines, '#a8c8e8', 4)) + ink(dome, 9) +
      shape('M98 206 V172 C98 154 158 154 158 172 V206 Z', '#2a3a5a', 7);
  }

  const frost = {
    name: 'Ice Age', rarity: 'rare',
    tiers: { general: ['#4fb3ff', '#13508a'], field: ['#8a6ad6', '#2e1670'], company: ['#2fae9a', '#0f4a40'], enlisted: ['#5a6a8e', '#1e2638'],
      spy: ['#8ac8e8', '#3a6a8a'], flag: ['#9fd0f0', '#4a8ab8'], unknown: UNK },
    medal: (t) => c.snowcapMedal(t[0], t[1]), area: { s: 0.86, dx: 0, dy: 6 },
    general: snowflakeMark, field: snowman, company: mitten, enlisted: iceBar,
    spy: penguin, flag: igloo, mystery: () => mysteryMark(SILVER),
  };

  // --- Volcano Island ------------------------------------------------------------------------------

  function flameMark(cx, cy, r) {
    const q = Q(cx, cy, r);
    const outer = `M${q(0, -0.98)} C${q(0.32, -0.6)} ${q(0.8, -0.3)} ${q(0.72, 0.3)} C${q(0.68, 0.78)} ${q(0.3, 0.95)} ${q(0, 0.95)} C${q(-0.3, 0.95)} ${q(-0.72, 0.78)} ${q(-0.72, 0.3)} ` +
      `C${q(-0.72, -0.1)} ${q(-0.42, -0.3)} ${q(-0.36, -0.55)} C${q(-0.16, -0.36)} ${q(-0.1, -0.5)} ${q(0, -0.98)} Z`;
    const inner = `M${q(0, -0.2)} C${q(0.22, 0.05)} ${q(0.42, 0.25)} ${q(0.38, 0.55)} C${q(0.34, 0.8)} ${q(-0.34, 0.8)} ${q(-0.38, 0.55)} C${q(-0.4, 0.3)} ${q(-0.1, 0.1)} ${q(0, -0.2)} Z`;
    return shape(outer, '#ff6a1a', lw(r)) + fill(inner, '#ffe14d');
  }
  function volcanoMark(cx, cy, r) {
    const q = Q(cx, cy, r);
    const cone = `M${q(-0.98, 0.9)} L${q(-0.32, -0.42)} H${fmt(cx + r * 0.32)} L${q(0.98, 0.9)} Z`;
    const lava = `M${q(-0.32, -0.42)} H${fmt(cx + r * 0.32)} L${q(0.22, -0.18)} L${q(0.3, 0.2)} L${q(0.12, -0.02)} L${q(0.0, 0.32)} L${q(-0.12, -0.08)} L${q(-0.3, 0.08)} L${q(-0.22, -0.2)} Z`;
    return circ(cx - r * 0.18, cy - r * 0.78, r * 0.2, '#c8c0d0', lw(r) * 0.4) + circ(cx + r * 0.12, cy - r * 0.86, r * 0.16, '#c8c0d0', lw(r) * 0.4) +
      shape(cone, '#8a5a4a', lw(r) * 0.8) + fill(lava, '#ff6a1a') + fill(P([[cx - r * 0.32, cy - r * 0.42], [cx + r * 0.32, cy - r * 0.42], [cx, cy - r * 0.32]]), '#ffe14d') + ink(cone, lw(r) * 0.8);
  }
  function obsidian(cx, cy, r) {
    const w = lw(r) * 0.7;
    const shard = (pts, light, dark) => {
      const p = pts.map(([x, y]) => [cx + x * r, cy + y * r]);
      return fill(P([p[0], p[1], p[2]]), light) + fill(P([p[0], p[2], p[3]]), dark) + ink(P(p), w);
    };
    return shard([[-0.55, -0.4], [-0.75, 0.85], [-0.2, 0.85], [-0.25, 0.1]], '#8a6ad6', '#4a2a8a') +
      shard([[0.5, -0.3], [0.25, 0.85], [0.78, 0.85], [0.8, 0.2]], '#8a6ad6', '#4a2a8a') +
      shard([[0, -0.98], [-0.38, 0.88], [0.4, 0.88], [0.32, -0.2]], '#b8a0ff', '#5a3aa8');
  }
  function magmaBar(cx, cy, big) {
    const [w, h] = barBox(big);
    const crack = `M${fmt(cx - w * 0.42)} ${fmt(cy)} L${fmt(cx - w * 0.25)} ${fmt(cy - h * 0.25)} L${fmt(cx - w * 0.08)} ${fmt(cy + h * 0.2)} L${fmt(cx + w * 0.12)} ${fmt(cy - h * 0.2)} L${fmt(cx + w * 0.3)} ${fmt(cy + h * 0.15)} L${fmt(cx + w * 0.42)} ${fmt(cy - h * 0.05)}`;
    return rect(cx - w / 2, cy - h / 2, w, h, h * 0.3, '#3a3030', 7) + stroke(crack, '#ff6a1a', h * 0.22) + stroke(crack, '#ffe14d', h * 0.08);
  }
  function salamander() {
    const body = 'M60 150 C60 120 90 108 120 118 C150 128 168 118 182 100 C190 90 206 92 208 104 C210 118 196 126 186 132 C166 146 150 162 120 162 C104 162 96 172 100 186 C104 200 120 204 132 196 C124 214 92 216 80 200 C68 186 76 166 88 160 C76 160 60 162 60 150 Z';
    return stroke('M96 136 L80 112 M104 158 L86 182 M160 140 L176 164 M166 122 L182 98', INK, 14) + stroke('M96 136 L80 112 M104 158 L86 182 M160 140 L176 164 M166 122 L182 98', '#ff8a3a', 7) +
      shape(body, '#ff8a3a', 8) + circ(120, 136, 7, '#2a2236') + circ(148, 132, 6, '#2a2236') + circ(168, 120, 5, '#2a2236') + circ(198, 102, 5, INK) + circ(199, 101, 1.6, '#ffffff');
  }
  function torch() {
    return rect(116, 120, 24, 104, 8, '#8a5a3a', 7) + rect(106, 106, 44, 26, 6, '#a8743a', 7) + stroke('M108 114 H148 M108 124 H148', '#6a4422', 3) +
      flameMark(128, 72, 52);
  }

  const volcano = {
    name: 'Volcano Island', rarity: 'rare',
    tiers: { general: ['#2bb3c0', '#0b4a52'], field: ['#3fae6a', '#0f4a22'], company: ['#ff9a3a', '#a8400e'], enlisted: ['#7b4fd0', '#2c1458'],
      spy: ['#4a3f3a', '#100a0a'], flag: ['#fff0d8', '#e8c890'], unknown: UNK },
    medal: (t) => c.lavaMedal(t[0], t[1]), area: { s: 0.86, dx: 0, dy: 0 },
    general: flameMark, field: volcanoMark, company: obsidian, enlisted: magmaBar,
    spy: salamander, flag: torch, mystery: () => mysteryMark({ light: '#ffd27a', mid: '#ff8a1f', dark: '#c8401a' }),
  };

  // --- Sweethearts ---------------------------------------------------------------------------------

  function rose(cx, cy, r) {
    const w = lw(r) * 0.7;
    let s = ell(cx - r * 0.52, cy + r * 0.62, r * 0.32, r * 0.14, '#3fa04a', w * 0.7, -25) + ell(cx + r * 0.52, cy + r * 0.62, r * 0.32, r * 0.14, '#3fa04a', w * 0.7, 25);
    s += circ(cx, cy, r * 0.72, '#e8344e', w);
    for (const [rr, a0] of [[0.52, 20], [0.34, 140], [0.18, 260]]) {
      s += stroke(`M${polar(cx, cy, r * rr, a0).map(fmt).join(' ')} A${fmt(r * rr)} ${fmt(r * rr)} 0 1 1 ${polar(cx, cy, r * rr, a0 + 250).map(fmt).join(' ')}`, '#a8141f', Math.max(2.5, r * 0.08));
    }
    return s + ell(cx - r * 0.32, cy - r * 0.38, r * 0.16, r * 0.08, '#ff8aa0', 0, -35);
  }
  function loveLetter(cx, cy, r) {
    const w = lw(r) * 0.7;
    return rect(cx - r * 0.86, cy - r * 0.56, r * 1.72, r * 1.12, r * 0.08, '#fff6f8', w) +
      stroke(`M${fmt(cx - r * 0.86)} ${fmt(cy - r * 0.56)} L${fmt(cx)} ${fmt(cy + r * 0.08)} L${fmt(cx + r * 0.86)} ${fmt(cy - r * 0.56)}`, INK, w * 0.7) +
      shape(heartPath(cx, cy + r * 0.12, r * 0.3), '#e8344e', w * 0.6);
  }
  function heartArrow(cx, cy, r) {
    const w = lw(r) * 0.7;
    const shaft = `M${fmt(cx - r * 0.95)} ${fmt(cy + r * 0.6)} L${fmt(cx + r * 0.8)} ${fmt(cy - r * 0.55)}`;
    return stroke(shaft, INK, r * 0.2) + stroke(shaft, '#ffcf3f', r * 0.09) +
      shape(heartPath(cx, cy + r * 0.05, r * 0.72), '#ff6f9f', w) + ell(cx - r * 0.3, cy - r * 0.2, r * 0.12, r * 0.08, '#ffd6e6', 0, -35) +
      stroke(`M${fmt(cx + r * 0.2)} ${fmt(cy - r * 0.15)} L${fmt(cx + r * 0.8)} ${fmt(cy - r * 0.55)}`, INK, r * 0.2) + stroke(`M${fmt(cx + r * 0.2)} ${fmt(cy - r * 0.15)} L${fmt(cx + r * 0.8)} ${fmt(cy - r * 0.55)}`, '#ffcf3f', r * 0.09) +
      shape(P([[cx + r * 0.98, cy - r * 0.68], [cx + r * 0.62, cy - r * 0.62], [cx + r * 0.84, cy - r * 0.36]]), '#c8ccd8', w * 0.5) +
      shape(P([[cx - r * 0.95, cy + r * 0.6], [cx - r * 0.95, cy + r * 0.32], [cx - r * 0.78, cy + r * 0.48]]), '#ff6f9f', w * 0.5);
  }
  function ribbonBar(cx, cy, big) {
    const [w, h] = barBox(big);
    const rh = h * 0.56;
    return rect(cx - w / 2, cy - rh / 2, w, rh, 3, '#ff8ec0', 6) + rect(cx - w / 2, cy - rh * 0.1, w, rh * 0.2, 0, '#ffc2d8') +
      ell(cx - h * 0.42, cy, h * 0.42, h * 0.28, '#ff6f9f', 5, 15) + ell(cx + h * 0.42, cy, h * 0.42, h * 0.28, '#ff6f9f', 5, -15) + circ(cx, cy, h * 0.18, '#e8344e', 4);
  }
  function chocoBox() {
    return shape(heartPath(128, 132, 92), '#c8203a', 10) + shape(heartPath(128, 132, 70), '#7a3a2a', 6) +
      circ(104, 112, 12, '#5a2a1a', 4) + circ(152, 112, 12, '#5a2a1a', 4) + circ(128, 150, 12, '#5a2a1a', 4) + circ(128, 112, 10, '#ffcf3f', 4) +
      ell(104, 80, 22, 12, '#ffcf3f', 6, 25) + ell(152, 80, 22, 12, '#ffcf3f', 6, -25) + circ(128, 86, 10, '#ffe680', 5);
  }
  function heartBalloon() {
    return stroke('M128 160 C112 184 144 200 124 230', INK, 4) + shape(heartPath(128, 98, 84), '#ff6f9f', 10) +
      ell(96, 72, 16, 10, '#ffffff', 0, -35, 'opacity="0.75"') + shape('M118 160 L138 160 L128 172 Z', '#ff6f9f', 5);
  }

  const hearts = {
    name: 'Sweethearts', rarity: 'rare',
    tiers: { general: ['#ff8ec0', '#b8306a'], field: ['#e8344e', '#7a0f1f'], company: ['#9b5cf0', '#3a1670'], enlisted: ['#3fb8a0', '#0f5a4a'],
      spy: ['#4a2a3a', '#140a10'], flag: ['#fff0f4', '#f6c8d8'], unknown: UNK },
    medal: (t) => c.laceMedal(t[0], t[1]), area: { s: 0.86, dx: 0, dy: 0 },
    general: rose, field: loveLetter, company: heartArrow, enlisted: ribbonBar,
    spy: chocoBox, flag: heartBalloon, mystery: () => mysteryMark({ light: '#ffd6e6', mid: '#ff6fa8', dark: '#d13a7c' }),
  };

  // --- Lucky Lanterns ------------------------------------------------------------------------------

  function holedCoin(cx, cy, r) {
    const w = lw(r);
    return circ(cx, cy, r * 0.86, '#ffcf3f', w) + circ(cx, cy, r * 0.66, 'none', 0, `stroke="#ef9f0f" stroke-width="${fmt(Math.max(2, r * 0.07))}"`) +
      rect(cx - r * 0.24, cy - r * 0.24, r * 0.48, r * 0.48, r * 0.04, '#8a1a1a', w * 0.6) +
      circ(cx, cy - r * 0.46, r * 0.08, '#ef9f0f') + circ(cx, cy + r * 0.46, r * 0.08, '#ef9f0f') + circ(cx - r * 0.46, cy, r * 0.08, '#ef9f0f') + circ(cx + r * 0.46, cy, r * 0.08, '#ef9f0f') +
      ell(cx - r * 0.42, cy - r * 0.45, r * 0.16, r * 0.08, '#fff3b8', 0, -35);
  }
  function redLantern(cx, cy, r) {
    const w = lw(r) * 0.8;
    return stroke(`M${fmt(cx)} ${fmt(cy - r * 0.98)} V${fmt(cy - r * 0.7)}`, INK, Math.max(2.5, r * 0.07)) +
      ell(cx, cy, r * 0.8, r * 0.62, '#e8283c', w) + ell(cx, cy, r * 0.38, r * 0.62, 'none', 0, 0, `stroke="#a8141f" stroke-width="${fmt(Math.max(2, r * 0.06))}"`) +
      ell(cx - r * 0.28, cy - r * 0.16, r * 0.2, r * 0.14, '#ff6a5a', 0, 0, 'opacity="0.6"') +
      rect(cx - r * 0.42, cy - r * 0.8, r * 0.84, r * 0.2, r * 0.05, '#ffcf3f', w * 0.6) + rect(cx - r * 0.42, cy + r * 0.6, r * 0.84, r * 0.2, r * 0.05, '#ffcf3f', w * 0.6) +
      rect(cx - r * 0.07, cy + r * 0.8, r * 0.14, r * 0.2, 1, '#ffcf3f');
  }
  function ingot(cx, cy, r) {
    const q = Q(cx, cy, r);
    const boat = `M${q(-0.98, -0.1)} C${q(-0.8, 0.7)} ${q(0.8, 0.7)} ${q(0.98, -0.1)} C${q(0.6, 0.12)} ${q(-0.6, 0.12)} ${q(-0.98, -0.1)} Z`;
    const dome = `M${q(-0.5, 0.06)} C${q(-0.5, -0.66)} ${q(0.5, -0.66)} ${q(0.5, 0.06)} Z`;
    return shape(dome, '#ffcf3f', lw(r) * 0.8) + ell(cx - r * 0.18, cy - r * 0.28, r * 0.12, r * 0.08, '#fff3b8', 0, -30) + shape(boat, '#ffcf3f', lw(r) * 0.8) +
      fill(`M${q(-0.6, 0.3)} C${q(-0.2, 0.5)} ${q(0.2, 0.5)} ${q(0.6, 0.3)}`, 'none') + stroke(`M${q(-0.62, 0.3)} C${q(-0.2, 0.48)} ${q(0.2, 0.48)} ${q(0.62, 0.3)}`, '#ef9f0f', Math.max(2, r * 0.07));
  }
  function firecrackerBar(cx, cy, big) {
    const [w, h] = barBox(big);
    const n = 6;
    const cw = w / n;
    let s = stroke(`M${fmt(cx - w / 2)} ${fmt(cy - h / 2 - 4)} H${fmt(cx + w / 2)}`, INK, 4);
    for (let i = 0; i < n; i++) {
      const x = cx - w / 2 + i * cw + 2;
      s += rect(x, cy - h / 2, cw - 4, h, 3, '#e8283c', 4) + rect(x, cy - h * 0.12, cw - 4, h * 0.24, 0, '#ffcf3f') + rect(x, cy - h / 2, cw - 4, h, 3, 'none', 4);
    }
    return s;
  }
  function redEnvelope() {
    return rect(62, 40, 132, 180, 12, '#e8283c', 9) + fill('M62 52 Q128 120 194 52 V40 H62 Z', '#c81a2e') + stroke('M66 50 Q128 116 190 50', INK, 6) +
      circ(128, 116, 30, '#ffcf3f', 7) + rect(118, 106, 20, 20, 2, '#c81a2e', 4) + stroke('M86 170 H170 M96 190 H160', '#ffcf3f', 6);
  }
  function mandarin() {
    return circ(128, 140, 76, '#ff9a2e', 10) + ell(98, 112, 18, 12, '#ffd27a', 0, -30, 'opacity="0.7"') + circ(160, 172, 3, '#e8781a') + circ(140, 188, 3, '#e8781a') +
      circ(176, 140, 3, '#e8781a') + stroke('M128 66 V52', INK, 7) + ell(104, 56, 26, 12, '#3fa04a', 6, -20) + ell(150, 52, 24, 11, '#2f8a3a', 6, 25);
  }

  const lunar = {
    name: 'Lucky Lanterns', rarity: 'epic',
    tiers: { general: ['#d62828', '#6a0f0f'], field: ['#ffb020', '#a8500a'], company: ['#2fae6a', '#0f4a2a'], enlisted: ['#8a4ad6', '#2e1670'],
      spy: ['#3a2a2a', '#100a0a'], flag: ['#fff0d8', '#f0d090'], unknown: UNK },
    medal: (t) => c.studMedal(t[0], t[1]), area: { s: 0.86, dx: 0, dy: 0 },
    general: holedCoin, field: redLantern, company: ingot, enlisted: firecrackerBar,
    spy: redEnvelope, flag: mandarin, mystery: () => mysteryMark(GOLD),
  };

  // --- Harvest Time --------------------------------------------------------------------------------

  function mapleLeaf(cx, cy, r) {
    const pts = [[0, -1], [0.16, -0.62], [0.45, -0.72], [0.36, -0.36], [0.92, -0.42], [0.72, -0.12], [0.86, 0.06], [0.42, 0.18], [0.5, 0.42],
      [0.06, 0.34], [0.06, 0.95], [-0.06, 0.95], [-0.06, 0.34], [-0.5, 0.42], [-0.42, 0.18], [-0.86, 0.06], [-0.72, -0.12], [-0.92, -0.42], [-0.36, -0.36],
      [-0.45, -0.72], [-0.16, -0.62]];
    return shape(PN(cx, cy, r, pts), '#ff6a2a', lw(r) * 0.8) +
      stroke(`M${fmt(cx)} ${fmt(cy + r * 0.34)} V${fmt(cy - r * 0.6)} M${fmt(cx)} ${fmt(cy)} L${fmt(cx + r * 0.5)} ${fmt(cy - r * 0.26)} M${fmt(cx)} ${fmt(cy)} L${fmt(cx - r * 0.5)} ${fmt(cy - r * 0.26)}`, '#c8401a', Math.max(2, r * 0.06));
  }
  function acorn(cx, cy, r) {
    const q = Q(cx, cy, r);
    const nut = `M${q(-0.5, -0.1)} C${q(-0.56, 0.5)} ${q(-0.2, 0.9)} ${q(0, 0.96)} C${q(0.2, 0.9)} ${q(0.56, 0.5)} ${q(0.5, -0.1)} Z`;
    const cap = `M${q(-0.66, -0.06)} C${q(-0.66, -0.62)} ${q(0.66, -0.62)} ${q(0.66, -0.06)} Z`;
    return shape(nut, '#d8944a', lw(r) * 0.8) + ell(cx - r * 0.2, cy + r * 0.32, r * 0.08, r * 0.18, '#ffd8a0', 0, 10) + shape(cap, '#8a5a2a', lw(r) * 0.8) +
      clip(nid('ac'), cap, stroke(`M${q(-0.6, -0.42)} L${q(0.2, -0.06)} M${q(-0.2, -0.6)} L${q(0.6, -0.2)} M${q(0.6, -0.42)} L${q(-0.2, -0.06)} M${q(0.2, -0.6)} L${q(-0.6, -0.2)}`, '#6a4422', Math.max(1.6, r * 0.05))) +
      stroke(`M${q(0, -0.5)} L${q(0.1, -0.78)}`, INK, Math.max(3, r * 0.12));
  }
  function apple(cx, cy, r) {
    const q = Q(cx, cy, r);
    const d = `M${q(0, -0.5)} C${q(0.5, -0.86)} ${q(1.0, -0.4)} ${q(0.82, 0.26)} C${q(0.68, 0.8)} ${q(0.3, 0.92)} ${q(0, 0.78)} C${q(-0.3, 0.92)} ${q(-0.68, 0.8)} ${q(-0.82, 0.26)} C${q(-1.0, -0.4)} ${q(-0.5, -0.86)} ${q(0, -0.5)} Z`;
    return shape(d, '#e8344e', lw(r) * 0.8) + ell(cx - r * 0.38, cy - r * 0.2, r * 0.12, r * 0.22, '#ff9aa0', 0, 20) +
      stroke(`M${q(0, -0.5)} Q${q(0.02, -0.75)} ${q(0.12, -0.9)}`, INK, Math.max(3, r * 0.1)) + ell(cx + r * 0.32, cy - r * 0.78, r * 0.26, r * 0.12, '#3fa04a', lw(r) * 0.4, -25);
  }
  function hayBale(cx, cy, big) {
    const [w, h] = barBox(big);
    let s = rect(cx - w / 2, cy - h / 2, w, h, h * 0.2, '#f2c860', 0);
    for (let x = cx - w / 2 + 6; x < cx + w / 2 - 4; x += 9) s += stroke(`M${fmt(x)} ${fmt(cy - h * 0.38)} l4 ${fmt(h * 0.3)}`, '#c8963a', 2.5);
    return s + rect(cx - w * 0.28, cy - h / 2, 8, h, 0, '#a8323a') + rect(cx + w * 0.22, cy - h / 2, 8, h, 0, '#a8323a') + rect(cx - w / 2, cy - h / 2, w, h, h * 0.2, 'none', 7);
  }
  function scarecrowHat() {
    let straw = '';
    for (const [x0, x1] of [[60, 48], [76, 70], [180, 192], [196, 210], [120, 116], [140, 146]]) straw += stroke(`M${x0} 176 L${x1} 210`, INK, 9) + stroke(`M${x0} 176 L${x1} 210`, '#f2c860', 4);
    return straw + ell(128, 166, 112, 26, '#c8925a', 9) + shape('M76 164 C76 100 96 66 128 66 C160 66 180 100 180 164 Z', '#d8a85a', 9) +
      rect(76, 138, 104, 18, 0, '#a8323a', 6) + rect(140, 90, 26, 24, 2, '#5a7a9a', 4) + stroke('M146 96 l14 12 M160 96 l-14 12', '#ffffff', 2.5);
  }
  function cornCob() {
    const cob = 'M128 32 C162 32 172 92 168 150 C164 196 148 214 128 214 C108 214 92 196 88 150 C84 92 94 32 128 32 Z';
    let kernels = '';
    for (let y = 44; y < 210; y += 13) for (let x = 92; x < 168; x += 13) kernels += circ(x + ((y / 13) % 2) * 6, y, 5.5, '#ffd23f', 2);
    return shape('M128 214 C92 214 60 180 52 130 C78 150 100 176 118 214 Z', '#5cbf4a', 7) +
      fill(cob, '#ffe680') + clip(nid('cc'), cob, kernels) + ink(cob, 8) +
      shape('M128 216 C164 216 196 182 204 132 C178 152 156 178 138 216 Z', '#3fa04a', 7);
  }

  const harvest = {
    name: 'Harvest Time', rarity: 'common',
    tiers: { general: ['#3a7a9a', '#12304c'], field: ['#8a3a7a', '#3a0f30'], company: ['#5a8a3a', '#1f3a12'], enlisted: ['#a8323a', '#4a0f14'],
      spy: ['#4a3a2a', '#140f0a'], flag: ['#fff4dc', '#e6cf9c'], unknown: UNK },
    medal: (t) => c.basketMedal(t[0], t[1]), area: { s: 0.86, dx: 0, dy: 0 },
    general: mapleLeaf, field: acorn, company: apple, enlisted: hayBale,
    spy: scarecrowHat, flag: cornCob, mystery: () => mysteryMark(GOLD),
  };

  // --- Fruit Basket --------------------------------------------------------------------------------

  function strawberry(cx, cy, r) {
    const q = Q(cx, cy, r);
    const d = `M${q(0, 0.95)} C${q(-0.5, 0.7)} ${q(-0.86, 0.1)} ${q(-0.7, -0.32)} C${q(-0.5, -0.62)} ${q(0.5, -0.62)} ${q(0.7, -0.32)} C${q(0.86, 0.1)} ${q(0.5, 0.7)} ${q(0, 0.95)} Z`;
    let seeds = '';
    for (const [x, y] of [[-0.35, -0.2], [0, -0.25], [0.35, -0.2], [-0.42, 0.12], [-0.12, 0.08], [0.18, 0.1], [0.45, 0.12], [-0.25, 0.4], [0.1, 0.42], [0.3, 0.38], [-0.05, 0.66]]) {
      seeds += ell(cx + x * r, cy + y * r, r * 0.04, r * 0.07, '#ffe680');
    }
    const leaves = PN(cx, cy, r, [[0, -0.42], [-0.62, -0.62], [-0.3, -0.72], [-0.2, -0.98], [0, -0.74], [0.2, -0.98], [0.3, -0.72], [0.62, -0.62]]);
    return shape(d, '#e8344e', lw(r) * 0.8) + seeds + shape(leaves, '#3fa04a', lw(r) * 0.5);
  }
  function orangeSlice(cx, cy, r) {
    let seg = '';
    for (let i = 0; i < 8; i++) {
      const a0 = i * 45 + 4;
      const a1 = a0 + 37;
      seg += fill(P([[cx, cy], polar(cx, cy, r * 0.66, a0), polar(cx, cy, r * 0.7, (a0 + a1) / 2), polar(cx, cy, r * 0.66, a1)]), '#ffb03a');
    }
    return circ(cx, cy, r * 0.9, '#ff8a1f', lw(r) * 0.8) + circ(cx, cy, r * 0.76, '#fff4d8') + seg + circ(cx, cy, r * 0.08, '#fff4d8');
  }
  function cherries(cx, cy, r) {
    const stems = `M${fmt(cx - r * 0.42)} ${fmt(cy + r * 0.3)} Q${fmt(cx - r * 0.3)} ${fmt(cy - r * 0.4)} ${fmt(cx + r * 0.1)} ${fmt(cy - r * 0.86)} M${fmt(cx + r * 0.42)} ${fmt(cy + r * 0.3)} Q${fmt(cx + r * 0.3)} ${fmt(cy - r * 0.3)} ${fmt(cx + r * 0.1)} ${fmt(cy - r * 0.86)}`;
    return stroke(stems, INK, Math.max(4, r * 0.14)) + stroke(stems, '#5a8a2a', Math.max(2, r * 0.06)) + ell(cx + r * 0.36, cy - r * 0.8, r * 0.28, r * 0.12, '#3fa04a', lw(r) * 0.4, -20) +
      circ(cx - r * 0.42, cy + r * 0.46, r * 0.36, '#d8203a', lw(r) * 0.7) + circ(cx + r * 0.42, cy + r * 0.46, r * 0.36, '#d8203a', lw(r) * 0.7) +
      circ(cx - r * 0.54, cy + r * 0.34, r * 0.09, '#ffffff', 0, 'opacity="0.7"') + circ(cx + r * 0.3, cy + r * 0.34, r * 0.09, '#ffffff', 0, 'opacity="0.7"');
  }
  function bananaBar(cx, cy, big) {
    const [w, h] = barBox(big);
    const d = `M${fmt(cx - w / 2)} ${fmt(cy - h * 0.35)} Q${fmt(cx)} ${fmt(cy + h * 1.35)} ${fmt(cx + w / 2)} ${fmt(cy - h * 0.35)} Q${fmt(cx)} ${fmt(cy - h * 0.05)} ${fmt(cx - w / 2)} ${fmt(cy - h * 0.35)} Z`;
    return shape(d, '#ffd23f', 5) + circ(cx - w / 2 + 3, cy - h * 0.35, 4, '#5a3a1a') + circ(cx + w / 2 - 3, cy - h * 0.35, 4, '#5a3a1a') +
      stroke(`M${fmt(cx - w * 0.3)} ${fmt(cy + h * 0.12)} Q${fmt(cx)} ${fmt(cy + h * 0.5)} ${fmt(cx + w * 0.3)} ${fmt(cy + h * 0.12)}`, '#fff3b8', 3);
  }
  function pineapple() {
    const body = ellPath(128, 156, 58, 70);
    let grid = '';
    for (let i = -6; i <= 6; i++) grid += stroke(`M${70 + i * 22} 86 L${150 + i * 22} 230 M${186 - i * 22} 86 L${106 - i * 22} 230`, '#c8780a', 3);
    let leaves = '';
    for (const [x, y, rot] of [[128, 44, 0], [104, 58, -30], [152, 58, 30], [88, 74, -55], [168, 74, 55]]) leaves += ell(x, y, 11, 30, '#3fa04a', 6, rot);
    return leaves + fill(body, '#ffc93c') + clip(nid('pa'), body, grid) + ink(body, 9) +
      stroke('M72 132 H184', INK, 6) + ell(102, 140, 22, 15, '#2a2236', 5) + ell(154, 140, 22, 15, '#2a2236', 5) + stroke('M94 134 L104 130', '#ffffff', 3);
  }
  function watermelon() {
    const slice = 'M28 96 A100 100 0 0 0 228 96 Z';
    let seeds = '';
    for (const [x, y] of [[78, 120], [110, 136], [146, 136], [178, 120], [128, 160], [94, 158], [162, 158]]) seeds += ell(x, y, 5, 8, '#2a2236', 0, 0);
    return shape(slice, '#3fa04a', 10) + fill('M44 98 A84 84 0 0 0 212 98 Z', '#ffffff') + fill('M52 98 A76 76 0 0 0 204 98 Z', '#ff4f6a') + seeds + ink(slice, 10) +
      rect(118, 172, 20, 56, 6, '#c8a050', 6);
  }

  const fruit = {
    name: 'Fruit Basket', rarity: 'common',
    tiers: { general: ['#5cbf4a', '#1f5a1a'], field: ['#4f8fe6', '#13306a'], company: ['#ffd23f', '#b07a08'], enlisted: ['#8a4ad6', '#2e1670'],
      spy: ['#3a3550', '#0d0b16'], flag: ['#fff4dc', '#e6cf9c'], unknown: UNK },
    medal: (t) => c.citrusMedal(t[0], t[1]), area: { s: 0.86, dx: 0, dy: 0 },
    general: strawberry, field: orangeSlice, company: cherries, enlisted: bananaBar,
    spy: pineapple, flag: watermelon, mystery: () => mysteryMark(GOLD),
  };

  // --- Toy Chest -----------------------------------------------------------------------------------

  function rubberDuck(cx, cy, r) {
    const w = lw(r) * 0.8;
    const q = Q(cx, cy, r);
    const body = `M${q(-0.9, 0.2)} C${q(-0.9, 0.86)} ${q(0.7, 0.92)} ${q(0.86, 0.3)} C${q(0.92, 0.0)} ${q(0.6, -0.05)} ${q(0.3, 0.1)} L${q(-0.6, 0.12)} C${q(-0.8, -0.1)} ${q(-0.95, 0.0)} ${q(-0.9, 0.2)} Z`;
    return shape(body, '#ffd23f', w) + circ(cx - r * 0.1, cy - r * 0.42, r * 0.42, '#ffd23f', w) +
      shape(PN(cx, cy, r, [[-0.5, -0.42], [-0.96, -0.32], [-0.52, -0.22]]), '#ff8a1f', w * 0.6) + circ(cx - r * 0.2, cy - r * 0.52, r * 0.08, INK) +
      stroke(`M${q(-0.3, 0.42)} Q${q(0.1, 0.62)} ${q(0.5, 0.36)}`, '#ef9f0f', Math.max(2, r * 0.06));
  }
  function spinningTop(cx, cy, r) {
    const q = Q(cx, cy, r);
    const d = `M${q(-0.86, -0.12)} C${q(-0.86, -0.42)} ${q(0.86, -0.42)} ${q(0.86, -0.12)} L${q(0.06, 0.92)} H${fmt(cx - r * 0.06)} Z`;
    return rect(cx - r * 0.1, cy - r * 0.9, r * 0.2, r * 0.56, r * 0.06, '#8a5a3a', lw(r) * 0.5) + fill(d, '#3d8bff') +
      clip(nid('tp'), d, rect(cx - r, cy - r * 0.1, r * 2, r * 0.18, 0, '#ffd23f') + rect(cx - r, cy + r * 0.2, r * 2, r * 0.14, 0, '#e8344e')) + ink(d, lw(r) * 0.8);
  }
  function yoyo(cx, cy, r) {
    return stroke(`M${fmt(cx)} ${fmt(cy)} C${fmt(cx + r * 0.3)} ${fmt(cy - r * 0.6)} ${fmt(cx - r * 0.2)} ${fmt(cy - r * 0.7)} ${fmt(cx + r * 0.1)} ${fmt(cy - r * 1.02)}`, INK, Math.max(2.5, r * 0.07)) +
      circ(cx, cy + r * 0.1, r * 0.78, '#e8344e', lw(r) * 0.8) + circ(cx, cy + r * 0.1, r * 0.48, '#ffffff', lw(r) * 0.4) + circ(cx, cy + r * 0.1, r * 0.16, '#e8344e', lw(r) * 0.4) +
      ell(cx - r * 0.38, cy - r * 0.2, r * 0.14, r * 0.08, '#ffffff', 0, -35, 'opacity="0.6"');
  }
  function blocksBar(cx, cy, big) {
    const [w, h] = barBox(big);
    const n = big ? 3 : 4;
    const bw = w / n;
    const cols = ['#e8344e', '#3d8bff', '#ffd23f', '#3ddc84'];
    let s = '';
    for (let i = 0; i < n; i++) {
      const x = cx - w / 2 + i * bw;
      s += rect(x + 2, cy - h / 2, bw - 4, h, 4, cols[i % 4], 6);
      const mx = x + bw / 2;
      const m = h * 0.22;
      s += i % 3 === 0 ? circ(mx, cy, m, '#ffffff') : (i % 3 === 1 ? fill(P([[mx, cy - m], [mx + m, cy + m * 0.8], [mx - m, cy + m * 0.8]]), '#ffffff') :
        rect(mx - m * 0.8, cy - m * 0.8, m * 1.6, m * 1.6, 1, '#ffffff'));
    }
    return s;
  }
  function jackInBox() {
    let spring = '';
    for (let i = 0; i < 5; i++) spring += `M${i % 2 ? 108 : 148} ${150 - i * 12} L${i % 2 ? 148 : 108} ${144 - i * 12} `;
    return stroke(spring, INK, 10) + stroke(spring, '#c8ccd8', 5) + circ(128, 76, 36, '#ffd23f', 8) + circ(116, 70, 5, INK) + circ(140, 70, 5, INK) +
      stroke('M112 86 Q128 98 144 86', INK, 5) + circ(128, 40, 9, '#e8344e', 5) + rect(54, 150, 148, 76, 8, '#3d8bff', 9) +
      rect(54, 150, 148, 18, 4, '#e8344e', 6) + shape(P(starPoints(128, 196, 16, 5, 0.45)), '#ffd23f', 4);
  }
  function kite() {
    const k2 = 'M128 30 L196 106 L128 196 L60 106 Z';
    return stroke('M128 196 C140 214 112 224 128 238', INK, 4) + ell(140, 214, 10, 6, '#3d8bff', 4, 30) + ell(116, 228, 10, 6, '#ffd23f', 4, -30) +
      fill(k2, '#e8344e') + fill('M128 30 L196 106 L128 106 Z', '#ffd23f') + fill('M128 106 L60 106 L128 196 Z', '#ffd23f') + ink(k2, 9) +
      stroke('M128 30 V196 M60 106 H196', INK, 4);
  }

  const toys = {
    name: 'Toy Chest', rarity: 'common',
    tiers: { general: ['#ff4f5a', '#8a0f1a'], field: ['#ffcf3f', '#b07a08'], company: ['#2bb3c0', '#0b4a52'], enlisted: ['#8a6ad6', '#2e1670'],
      spy: ['#6a5680', '#221a2b'], flag: ['#fff6e4', '#f3d39f'], unknown: UNK },
    medal: (t) => c.blockMedal(t[0], t[1]), area: { s: 0.88, dx: 0, dy: 0 },
    general: rubberDuck, field: spinningTop, company: yoyo, enlisted: blocksBar,
    spy: jackInBox, flag: kite, mystery: () => mysteryMark(GOLD),
  };

  // --- Street Art ----------------------------------------------------------------------------------

  function sprayCan(cx, cy, r) {
    const w = lw(r) * 0.7;
    return rect(cx - r * 0.38, cy - r * 0.42, r * 0.76, r * 1.34, r * 0.16, '#ff3d7f', w) + rect(cx - r * 0.38, cy + r * 0.08, r * 0.76, r * 0.3, 0, '#ffffff', w * 0.5) +
      rect(cx - r * 0.26, cy - r * 0.7, r * 0.52, r * 0.3, r * 0.08, '#c8ccd8', w * 0.8) + rect(cx - r * 0.08, cy - r * 0.92, r * 0.16, r * 0.24, 2, '#5a566e', w * 0.5) +
      circ(cx + r * 0.42, cy - r * 0.86, r * 0.06, '#3ddcff') + circ(cx + r * 0.6, cy - r * 0.94, r * 0.08, '#3ddcff') + circ(cx + r * 0.58, cy - r * 0.72, r * 0.05, '#3ddcff');
  }
  function sneaker(cx, cy, r) {
    const q = Q(cx, cy, r);
    const d = `M${q(-0.7, -0.9)} H${fmt(cx - r * 0.15)} L${q(-0.1, -0.1)} C${q(0.3, -0.05)} ${q(0.9, 0.1)} ${q(0.95, 0.45)} L${q(0.95, 0.62)} H${fmt(cx - r * 0.8)} Z`;
    return fill(d, '#3ddcff') + fill(PN(cx, cy, r, [[-0.8, 0.42], [0.95, 0.42], [0.95, 0.62], [-0.8, 0.62]]), '#ffffff') + ink(d, lw(r) * 0.8) +
      stroke(`M${q(-0.62, -0.6)} H${fmt(cx - r * 0.25)} M${q(-0.6, -0.36)} H${fmt(cx - r * 0.2)} M${q(-0.56, -0.12)} H${fmt(cx - r * 0.12)}`, '#ffffff', Math.max(2, r * 0.07)) +
      stroke(`M${q(-0.8, 0.42)} H${fmt(cx + r * 0.95)}`, INK, lw(r) * 0.4) + circ(cx - r * 0.5, cy + r * 0.12, r * 0.12, '#ff3d7f');
  }
  function starTag(cx, cy, r) {
    const drip = (x, len) => stroke(`M${fmt(cx + x * r)} ${fmt(cy + r * 0.2)} V${fmt(cy + r * (0.2 + len))}`, INK, r * 0.2) + stroke(`M${fmt(cx + x * r)} ${fmt(cy + r * 0.2)} V${fmt(cy + r * (0.2 + len))}`, '#ffd23f', r * 0.1);
    return drip(-0.3, 0.72) + drip(0.22, 0.56) + shape(P(starPoints(cx, cy - r * 0.08, r * 0.86, 5, 0.46, -100)), '#ffd23f', lw(r) * 0.8) +
      fill(P(starPoints(cx - r * 0.06, cy - r * 0.12, r * 0.4, 5, 0.46, -100)), '#fff3b8');
  }
  function skateboard(cx, cy, big) {
    const [w, h] = barBox(big);
    const dh = h * 0.42;
    const deck = `M${fmt(cx - w / 2 + dh)} ${fmt(cy - dh)} H${fmt(cx + w / 2 - dh)} Q${fmt(cx + w / 2 + 4)} ${fmt(cy - dh)} ${fmt(cx + w / 2)} ${fmt(cy - dh - 8)} ` +
      `Q${fmt(cx + w / 2 + 6)} ${fmt(cy)} ${fmt(cx + w / 2 - dh)} ${fmt(cy)} H${fmt(cx - w / 2 + dh)} Q${fmt(cx - w / 2 - 6)} ${fmt(cy)} ${fmt(cx - w / 2)} ${fmt(cy - dh - 8)} Q${fmt(cx - w / 2 - 4)} ${fmt(cy - dh)} ${fmt(cx - w / 2 + dh)} ${fmt(cy - dh)} Z`;
    return circ(cx - w * 0.3, cy + h * 0.2, h * 0.26, '#ffd23f', 5) + circ(cx + w * 0.3, cy + h * 0.2, h * 0.26, '#ffd23f', 5) + shape(deck, '#7cff4f', 6) +
      stroke(`M${fmt(cx - w * 0.25)} ${fmt(cy - dh * 0.5)} H${fmt(cx + w * 0.25)}`, '#ff3d7f', dh * 0.3);
  }
  function respirator() {
    return stroke('M40 96 C60 84 196 84 216 96', INK, 10) + stroke('M40 96 C60 84 196 84 216 96', '#5a566e', 5) +
      shape('M70 92 C80 70 176 70 186 92 C200 132 176 186 128 190 C80 186 56 132 70 92 Z', '#a9b2c8', 9) +
      circ(78, 150, 30, '#ff3d7f', 8) + circ(178, 150, 30, '#ff3d7f', 8) + circ(78, 150, 14, '#2a2236', 4) + circ(178, 150, 14, '#2a2236', 4) +
      rect(112, 140, 32, 36, 8, '#5a566e', 6) + stroke('M118 150 H138 M118 160 H138 M118 170 H138', '#a9b2c8', 3);
  }
  function boombox() {
    return stroke('M76 76 V52 H180 V76', INK, 12) + stroke('M76 76 V52 H180 V76', '#a9b2c8', 6) + rect(28, 74, 200, 128, 16, '#3a3550', 9) +
      circ(80, 144, 34, '#2a2236', 7) + circ(176, 144, 34, '#2a2236', 7) + circ(80, 144, 16, '#ff3d7f', 4) + circ(176, 144, 16, '#3ddcff', 4) +
      rect(108, 88, 40, 24, 4, '#ffd23f', 5) + rect(112, 124, 32, 50, 4, '#c8ccd8', 5) + circ(50, 96, 5, '#7cff4f');
  }

  const street = {
    name: 'Street Art', rarity: 'rare',
    tiers: { general: ['#7b4fd0', '#2c1458'], field: ['#e86a2a', '#7a2a08'], company: ['#e8344e', '#6a0f1f'], enlisted: ['#3a62b0', '#13306a'],
      spy: ['#3a3550', '#0d0b16'], flag: ['#f4f4f4', '#c8c8d8'], unknown: UNK },
    medal: (t) => c.stickerMedal(t[0], t[1]), area: { s: 0.86, dx: 0, dy: 0 },
    general: sprayCan, field: sneaker, company: starTag, enlisted: skateboard,
    spy: respirator, flag: boombox, mystery: () => mysteryMark({ light: '#e8ffd0', mid: '#7cff4f', dark: '#2a8a0f' }),
  };

  // --- Crown Jewels --------------------------------------------------------------------------------

  function imperialCrown(cx, cy, r) {
    const w = lw(r) * 0.7;
    const q = Q(cx, cy, r);
    const arches = `M${q(-0.78, 0.25)} C${q(-0.82, -0.6)} ${q(-0.1, -0.7)} ${q(0, -0.55)} C${q(0.1, -0.7)} ${q(0.82, -0.6)} ${q(0.78, 0.25)} Z`;
    return fill(arches, '#c8203a') + stroke(`M${q(-0.78, 0.25)} C${q(-0.82, -0.6)} ${q(-0.1, -0.7)} ${q(0, -0.55)} C${q(0.1, -0.7)} ${q(0.82, -0.6)} ${q(0.78, 0.25)} M${q(0, -0.55)} V${q(0, 0.25).split(' ')[1]}`, INK, r * 0.2) +
      stroke(`M${q(-0.78, 0.25)} C${q(-0.82, -0.6)} ${q(-0.1, -0.7)} ${q(0, -0.55)} C${q(0.1, -0.7)} ${q(0.82, -0.6)} ${q(0.78, 0.25)} M${q(0, -0.55)} V${q(0, 0.25).split(' ')[1]}`, '#ffcf3f', r * 0.1) +
      circ(cx, cy - r * 0.66, r * 0.14, '#ffe680', w * 0.6) + rect(cx - r * 0.86, cy + r * 0.2, r * 1.72, r * 0.42, r * 0.08, '#ffcf3f', w) +
      circ(cx, cy + r * 0.41, r * 0.12, '#3d8bff', w * 0.5) + circ(cx - r * 0.5, cy + r * 0.41, r * 0.09, '#2fae6a', w * 0.4) + circ(cx + r * 0.5, cy + r * 0.41, r * 0.09, '#2fae6a', w * 0.4) +
      rect(cx - r * 0.9, cy + r * 0.6, r * 1.8, r * 0.18, r * 0.08, '#ffffff', w * 0.6);
  }
  function royalOrb(cx, cy, r) {
    const w = lw(r) * 0.7;
    return rect(cx - r * 0.07, cy - r * 0.98, r * 0.14, r * 0.38, 2, '#ffcf3f', w * 0.5) + rect(cx - r * 0.2, cy - r * 0.86, r * 0.4, r * 0.12, 2, '#ffcf3f', w * 0.5) +
      circ(cx, cy + r * 0.12, r * 0.74, '#ffcf3f', w) + ell(cx - r * 0.3, cy - r * 0.18, r * 0.16, r * 0.1, '#fff3b8', 0, -30) +
      stroke(`M${fmt(cx - r * 0.74)} ${fmt(cy + r * 0.12)} H${fmt(cx + r * 0.74)} M${fmt(cx)} ${fmt(cy + r * 0.12)} V${fmt(cy - r * 0.62)}`, '#ef9f0f', r * 0.12) +
      circ(cx, cy + r * 0.12, r * 0.13, '#e8344e', w * 0.4) + circ(cx - r * 0.42, cy + r * 0.12, r * 0.08, '#3d8bff', w * 0.3) + circ(cx + r * 0.42, cy + r * 0.12, r * 0.08, '#3d8bff', w * 0.3);
  }
  function signetRing(cx, cy, r) {
    const gem = PN(cx, cy, r, [[-0.36, -0.5], [0.36, -0.5], [0.5, -0.24], [0, 0.06], [-0.5, -0.24]]);
    return circ(cx, cy + r * 0.28, r * 0.58, 'none', 0, `stroke="${INK}" stroke-width="${fmt(r * 0.34)}"`) + circ(cx, cy + r * 0.28, r * 0.58, 'none', 0, `stroke="#ffcf3f" stroke-width="${fmt(r * 0.2)}"`) +
      shape(gem, '#2fd08a', lw(r) * 0.6) + fill(PN(cx, cy, r, [[-0.36, -0.5], [0, -0.24], [-0.5, -0.24]]), '#b8ffd8') +
      stroke(`M${fmt(cx - r * 0.5)} ${fmt(cy - r * 0.24)} H${fmt(cx + r * 0.5)}`, INK, Math.max(1.5, r * 0.04));
  }
  function goldIngotBar(cx, cy, big) {
    const [w, h] = barBox(big);
    const d = P([[cx - w / 2 + h * 0.4, cy - h / 2], [cx + w / 2 - h * 0.4, cy - h / 2], [cx + w / 2, cy + h / 2], [cx - w / 2, cy + h / 2]]);
    return shape(d, '#ffcf3f', 7) + fill(P([[cx - w / 2 + h * 0.4, cy - h / 2], [cx + w / 2 - h * 0.4, cy - h / 2], [cx + w / 2 - h * 0.55, cy - h * 0.15], [cx - w / 2 + h * 0.55, cy - h * 0.15]]), '#fff3b8') +
      ink(d, 7) + rect(cx - h * 0.4, cy + h * 0.02, h * 0.8, h * 0.3, 2, '#ef9f0f');
  }
  function masquerade() {
    const mask = 'M28 104 C40 82 92 80 128 100 C164 80 216 82 228 104 C232 146 196 170 168 166 C150 164 140 150 128 150 C116 150 106 164 88 166 C60 170 24 146 28 104 Z';
    return ell(208, 70, 14, 46, '#2fae6a', 6, 30) + ell(224, 86, 12, 40, '#3d8bff', 6, 55) + rect(196, 150, 12, 82, 5, '#ffcf3f', 6) +
      shape(mask, '#7b2fd0', 9) + ell(86, 122, 26, 15, '#1d1736', 0, 10) + ell(170, 122, 26, 15, '#1d1736', 0, -10) +
      stroke('M44 100 C70 88 100 92 120 104 M136 104 C156 92 186 88 212 100', '#ffcf3f', 5) + circ(128, 112, 7, '#e8344e', 3);
  }
  function royalBanner() {
    const cloth = 'M84 54 H196 V176 L182 196 L168 176 L154 196 L140 176 L126 196 L112 176 L98 196 L84 176 Z';
    return rect(70, 40, 13, 188, 6, '#ffcf3f', 7) + circ(76, 36, 10, '#ffe680', 6) + shape(cloth, '#7b2fd0', 9) +
      fill(P([[84, 160], [196, 160], [196, 176], [182, 196], [168, 176], [154, 196], [140, 176], [126, 196], [112, 176], [98, 196], [84, 176]]), '#ffcf3f') + ink(cloth, 9) +
      imperialCrown(140, 104, 40);
  }

  const crown = {
    name: 'Crown Jewels', rarity: 'legendary',
    tiers: { general: ['#7b2fd0', '#2c0a58'], field: ['#c8203a', '#4a0814'], company: ['#1f6fd0', '#0a2a5a'], enlisted: ['#1f9a5a', '#0a3a1f'],
      spy: ['#2a2236', '#0a0810'], flag: ['#fff6e4', '#f0d8a0'], unknown: UNK },
    medal: (t) => c.jewelMedal(t[0], t[1]), area: { s: 0.82, dx: 0, dy: 0 },
    general: imperialCrown, field: royalOrb, company: signetRing, enlisted: goldIngotBar,
    spy: masquerade, flag: royalBanner, mystery: () => mysteryMark(GOLD),
  };

  return { pets, frost, volcano, hearts, lunar, harvest, fruit, toys, street, crown };
};
