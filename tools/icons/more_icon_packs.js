// Second set of themed rank-icon packs, drawn from scratch (no third-party glyphs). Required by
// generate_icon_packs.js, which passes in its SVG helpers and writes these packs with the rest.
//
// Same readability rules as every pack: the medallion colour (and the mark's shape) tells the rank
// group, and the number of marks counts the rank: 5–1 generals, 3–1 field and company officers,
// 3 or 1 enlisted bars; the Spy and the Flag get one big picture each. Every motif is generic
// (fruit, pets, chess pieces, weather, a jeepney, a parol...), never anything from a franchise.

module.exports = function morePacks(k) {
  const { fmt, P, fill, ink, shape, stroke, circ, ell, rect, polar, circlePath, lw, radial, gloss, starPoints, faceted, mysteryMark,
    circleMedal, pennant, INK, GOLD, SILVER } = k;

  // --- Helpers -----------------------------------------------------------------------------------

  let uid = 0;
  const nid = (p) => `${p}${uid++}`;
  // Point mapper for marks drawn in a unit box: q(x, y) -> "X Y" at (cx + x r, cy + y r).
  const Q = (cx, cy, r) => (x, y) => `${fmt(cx + x * r)} ${fmt(cy + y * r)}`;
  const PN = (cx, cy, r, pts) => P(pts.map(([x, y]) => [cx + x * r, cy + y * r]));
  const ellPath = (cx, cy, rx, ry) =>
    `M${fmt(cx - rx)} ${fmt(cy)} a${fmt(rx)} ${fmt(ry)} 0 1 0 ${fmt(2 * rx)} 0 a${fmt(rx)} ${fmt(ry)} 0 1 0 ${fmt(-2 * rx)} 0 Z`;
  // Union outlines: draw every piece's ink silhouette first (under), then every colour (over).
  const under = (d, w) => `<path d="${d}" fill="${INK}" stroke="${INK}" stroke-width="${fmt(w * 2)}" stroke-linejoin="round"/>`;
  const clip = (id, d, body) => `<defs><clipPath id="${id}"><path d="${d}"/></clipPath></defs><g clip-path="url(#${id})">${body}</g>`;
  const lin = (id, stops, x2 = 0, y2 = 1) => `<linearGradient id="${id}" x1="0" y1="0" x2="${x2}" y2="${y2}">` +
    stops.map(([o, c, a = 1]) => `<stop offset="${o}" stop-color="${c}" stop-opacity="${a}"/>`).join('') + '</linearGradient>';
  const UNK = ['#8b84a8', '#3a3552'];
  const barBox = (big) => (big ? [160, 44] : [142, 30]);
  const heartPath = (cx, cy, r) => {
    const q = Q(cx, cy, r);
    return `M${q(0, 0.82)} C${q(-1.3, 0.05)} ${q(-0.78, -1.05)} ${q(0, -0.42)} C${q(0.78, -1.05)} ${q(1.3, 0.05)} ${q(0, 0.82)} Z`;
  };
  // Pixel art from a shape test: n×n cells over the unit box, an ink cell round every filled one.
  function pixelize(cx, cy, r, n, colorAt) {
    const cell = (2 * r) / n;
    const grid = [];
    for (let j = 0; j < n; j++) {
      grid.push([]);
      for (let i = 0; i < n; i++) grid[j].push(colorAt(-1 + (i + 0.5) * (2 / n), -1 + (j + 0.5) * (2 / n)));
    }
    let s = '';
    for (let j = 0; j < n; j++) {
      for (let i = 0; i < n; i++) {
        const x = cx - r + i * cell;
        const y = cy - r + j * cell;
        if (grid[j][i]) {
          s += `<rect x="${fmt(x)}" y="${fmt(y)}" width="${fmt(cell + 0.4)}" height="${fmt(cell + 0.4)}" fill="${grid[j][i]}"/>`;
        } else {
          let near = false;
          for (const [di, dj] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
            const a = i + di;
            const b = j + dj;
            if (a >= 0 && b >= 0 && a < n && b < n && grid[b][a]) near = true;
          }
          if (near) s += `<rect x="${fmt(x)}" y="${fmt(y)}" width="${fmt(cell + 0.4)}" height="${fmt(cell + 0.4)}" fill="${INK}"/>`;
        }
      }
    }
    return s;
  }
  const inPoly = (x, y, pts) => {
    let inside = false;
    for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) {
      const [xi, yi] = pts[i];
      const [xj, yj] = pts[j];
      if ((yi > y) !== (yj > y) && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) inside = !inside;
    }
    return inside;
  };

  // --- Medallions ----------------------------------------------------------------------------------

  const disc = (r, w = 5) => `<circle cx="128" cy="128" r="${r}" fill="url(#m)" stroke="${INK}" stroke-width="${w}"/>`;

  // Scalloped rim (lace, petals, clouds): bumps drawn as one union with a single ink outline.
  function scallopMedal(c, e, n, rim, bump = 0.62, hole = null) {
    const r = ((2 * Math.PI * 104) / n) * bump;
    let s = `<defs>${radial('m', c, e)}</defs>`;
    for (let i = 0; i < n; i++) { const [x, y] = polar(128, 128, 103, (i * 360) / n); s += circ(x, y, r + 5, INK); }
    s += circ(128, 128, 108, INK);
    for (let i = 0; i < n; i++) { const [x, y] = polar(128, 128, 103, (i * 360) / n); s += circ(x, y, r, rim); }
    s += circ(128, 128, 104, rim);
    if (hole) for (let i = 0; i < n; i++) { const [x, y] = polar(128, 128, 106, (i * 360) / n); s += circ(x, y, r * 0.32, hole); }
    return s + disc(92) + gloss(0.14);
  }

  function banigMedal(c, e) {
    const cols = ['#e83a9a', '#2fae6a', '#ffcf3f', '#8a4ad6'];
    let s = `<defs>${radial('m', c, e)}</defs>` + circ(128, 128, 112, '#e8c890', 10);
    for (let i = 0; i < 24; i++) s += stroke(`M${polar(128, 128, 97, i * 15 + 7.5).map(fmt).join(' ')} L${polar(128, 128, 112, i * 15 + 14).map(fmt).join(' ')}`, '#c8a870', 1.6);
    for (let i = 0; i < 24; i++) {
      const a = i * 15;
      s += fill(P([polar(128, 128, 110, a), polar(128, 128, 104, a + 5), polar(128, 128, 98, a), polar(128, 128, 104, a - 5)]), cols[i % 4]);
    }
    return s + disc(94) + gloss(0.14);
  }

  function wreathMedal(c, e) {
    let s = `<defs>${radial('m', c, e)}</defs>` + circ(128, 128, 112, '#1f6a3a', 10);
    for (let i = 0; i < 30; i++) {
      const a = i * 12;
      const [x, y] = polar(128, 128, 104, a + (i % 2 ? 4 : -4));
      s += ell(x, y, 10, 5, i % 2 ? '#3fae5a' : '#2f8f4e', 2, a + (i % 2 ? 50 : -50));
    }
    for (const a of [20, 80, 140, 200, 260, 320]) {
      for (const d of [-5, 0, 5]) { const [x, y] = polar(128, 128, 106 + (d === 0 ? -4 : 0), a + d); s += circ(x, y, 3.6, '#e8344e', 1.6); }
    }
    return s + disc(93) + gloss(0.14);
  }

  function checkerMedal(c, e) {
    let s = `<defs>${radial('m', c, e)}</defs>` + circ(128, 128, 112, '#f4f2fa', 10);
    for (let i = 0; i < 32; i++) {
      const a0 = i * 11.25;
      const a1 = a0 + 11.25;
      if (i % 2) s += fill(P([polar(128, 128, 110, a0), polar(128, 128, 110, a1), polar(128, 128, 99, a1), polar(128, 128, 99, a0)]), '#2a2236');
    }
    return s + disc(98) + gloss(0.14);
  }

  function cardMedal(c, e) {
    return `<defs>${radial('m', c, e)}</defs>` + rect(36, 14, 184, 228, 22, '#fffdf6', 10) + rect(50, 28, 156, 200, 14, 'url(#m)', 5) +
      `<ellipse cx="96" cy="66" rx="40" ry="16" transform="rotate(-24 96 66)" fill="#ffffff" opacity="0.14"/>`;
  }

  function cloudMedal(c, e) {
    return scallopMedal(c, e, 14, '#ffffff', 0.7) + ell(128, 214, 60, 6, '#d8e4f6', 0, 0, 'opacity="0.6"');
  }

  function pixelMedal(c, e) {
    const s0 = 18;
    const a = 22;
    const b = 234;
    const pts = [[a + 2 * s0, a], [b - 2 * s0, a], [b - 2 * s0, a + s0], [b - s0, a + s0], [b - s0, a + 2 * s0], [b, a + 2 * s0],
      [b, b - 2 * s0], [b - s0, b - 2 * s0], [b - s0, b - s0], [b - 2 * s0, b - s0], [b - 2 * s0, b], [a + 2 * s0, b],
      [a + 2 * s0, b - s0], [a + s0, b - s0], [a + s0, b - 2 * s0], [a, b - 2 * s0], [a, a + 2 * s0], [a + s0, a + 2 * s0],
      [a + s0, a + s0], [a + 2 * s0, a + s0]];
    const inner = pts.map(([x, y]) => [128 + (x - 128) * 0.86, 128 + (y - 128) * 0.86]);
    return fill(P(pts), e) + fill(P(inner), c) + fill(P(inner.slice(0, 6).concat([[200, 60], [60, 60]])), '#ffffff', 'opacity="0.18"') + ink(P(pts), 9);
  }

  const neonRing = (d, color, w) => stroke(d, color, w * 3.2, 'opacity="0.18"') + stroke(d, color, w * 1.8, 'opacity="0.4"') +
    stroke(d, color, w) + stroke(d, '#ffffff', w * 0.38, 'opacity="0.85"');

  function retroMedal(color) {
    const id = nid('rg');
    let grid = '';
    for (const y of [150, 162, 178, 198, 224]) grid += stroke(`M20 ${y} H236`, '#ff4fa8', 2, 'opacity="0.5"');
    for (let i = -6; i <= 6; i++) grid += stroke(`M${128 + i * 9} 140 L${128 + i * 40} 250`, '#ff4fa8', 2, 'opacity="0.5"');
    return `<defs>${lin(id, [[0, '#3a1660'], [0.55, '#2a0e48'], [1, '#120624']])}</defs>` + circ(128, 128, 112, `url(#${id})`, 9) +
      clip(nid('rc'), circlePath(128, 128, 104), grid) + neonRing(circlePath(128, 128, 99), color, 5);
  }

  function brassMedal(c, e) {
    let s = `<defs>${radial('m', c, e)}</defs>` + circ(128, 128, 112, '#c8942a', 10) +
      `<circle cx="128" cy="128" r="104" fill="none" stroke="#ffd27a" stroke-width="3" opacity="0.7"/>`;
    for (let i = 0; i < 12; i++) { const [x, y] = polar(128, 128, 105, i * 30 + 15); s += circ(x, y, 4, '#ffe0a0', 2); }
    return s + disc(95) + gloss(0.14);
  }

  function marbleMedal(c, e) {
    return `<defs>${radial('m', c, e)}</defs>` + circ(128, 128, 112, '#f4f0e8', 10) +
      `<circle cx="128" cy="128" r="104" fill="none" stroke="#d4a017" stroke-width="7" stroke-dasharray="9 5"/>` +
      `<circle cx="128" cy="128" r="110" fill="none" stroke="#d4a017" stroke-width="2"/>` + disc(97) + gloss(0.14);
  }

  function dripMedal(c, e) {
    let drips = '';
    let slime = '';
    for (const [a, len] of [[205, 18], [228, 30], [252, 14], [275, 26], [300, 16], [322, 30], [338, 12]]) {
      const [x, y] = polar(128, 128, 100, a);
      drips += stroke(`M${fmt(x)} ${fmt(y)} V${fmt(y + len)}`, INK, 15) ;
      slime += stroke(`M${fmt(x)} ${fmt(y)} V${fmt(y + len)}`, '#8adc3a', 8) + circ(x, y + len, 6, '#8adc3a');
    }
    const arc = `M${polar(128, 128, 104, 195).map(fmt).join(' ')} A104 104 0 0 1 ${polar(128, 128, 104, 345).map(fmt).join(' ')}`;
    return `<defs>${radial('m', c, e)}</defs>` + circ(128, 128, 112, 'url(#m)', 10) + stroke(arc, INK, 22) + drips +
      stroke(arc, '#8adc3a', 14) + slime + stroke(arc, '#c8ff8a', 3, 'opacity="0.7"') + gloss(0.12);
  }

  function basketMedal(c, e) {
    return `<defs>${radial('m', c, e)}</defs>` + circ(128, 128, 112, '#a8703a', 10) +
      `<circle cx="128" cy="128" r="106" fill="none" stroke="#e8b878" stroke-width="7" stroke-dasharray="12 6"/>` +
      `<circle cx="128" cy="128" r="99" fill="none" stroke="#c8925a" stroke-width="7" stroke-dasharray="12 6" stroke-dashoffset="9"/>` +
      disc(93) + gloss(0.14);
  }

  function snowcapMedal(c, e) {
    let s = `<defs>${radial('m', c, e)}</defs>` + circ(128, 128, 112, 'url(#m)', 10) +
      `<circle cx="128" cy="128" r="99" fill="none" stroke="#ffffff" stroke-width="4" opacity="0.55"/>`;
    let ink2 = '';
    let snow = '';
    for (let a = 196; a <= 344; a += 12) {
      const [x, y] = polar(128, 128, 106, a);
      const r = 11 + 3 * Math.sin(a);
      ink2 += circ(x, y, r + 4, INK);
      snow += circ(x, y, r, '#ffffff');
    }
    return s + ink2 + snow + gloss(0.12);
  }

  function lavaMedal(c, e) {
    const pts = [];
    const jag = [0, 5, -3, 4, -5, 2, 6, -2, 3, -4, 5, -1, 2, -5, 4, -3, 6, -2];
    for (let i = 0; i < 36; i++) pts.push(polar(128, 128, 112 + jag[i % jag.length] * 0.9, i * 10));
    let cracks = '';
    for (const a of [20, 75, 140, 205, 260, 320]) {
      const [x0, y0] = polar(128, 128, 112, a);
      const [x1, y1] = polar(128, 128, 98, a + 6);
      const [x2, y2] = polar(128, 128, 92, a - 4);
      cracks += stroke(`M${fmt(x0)} ${fmt(y0)} L${fmt(x1)} ${fmt(y1)} L${fmt(x2)} ${fmt(y2)}`, '#ff8a1f', 3.5);
    }
    return `<defs>${radial('m', c, e)}</defs>` + fill(P(pts), '#3a3030') + ink(P(pts), 10) + cracks + disc(91) + gloss(0.12);
  }

  function studMedal(c, e) {
    let s = `<defs>${radial('m', c, e)}</defs>` + circ(128, 128, 112, 'url(#m)', 10) +
      `<circle cx="128" cy="128" r="101" fill="none" stroke="#ffcf3f" stroke-width="6"/>`;
    for (let i = 0; i < 8; i++) { const [x, y] = polar(128, 128, 101, i * 45); s += circ(x, y, 7, '#ffe680', 2.5); }
    return s + gloss(0.14);
  }

  function jewelMedal(c, e) {
    let s = scallopMedal(c, e, 16, '#ffcf3f', 0.6);
    const gems = [['#e8344e', 0], ['#3d8bff', 90], ['#2fae6a', 180], ['#ffffff', 270]];
    for (const [g, a] of gems) {
      const [x, y] = polar(128, 128, 104, a - 90);
      s += fill(P([[x, y - 10], [x + 9, y], [x, y + 10], [x - 9, y]]), g) + ink(P([[x, y - 10], [x + 9, y], [x, y + 10], [x - 9, y]]), 3);
    }
    return s;
  }

  function blockMedal(c, e) {
    return `<defs>${radial('m', c, e)}</defs>` + rect(20, 20, 216, 216, 42, 'url(#m)', 10) +
      `<rect x="36" y="36" width="184" height="184" rx="30" fill="none" stroke="#ffffff" stroke-width="5" opacity="0.45"/>` + gloss(0.16);
  }

  function stickerMedal(c, e) {
    let splat = '';
    for (const [a, rr, sz] of [[30, 120, 6], [62, 122, 4], [150, 121, 5], [210, 119, 7], [250, 123, 4], [320, 120, 5]]) {
      const [x, y] = polar(128, 128, rr, a);
      splat += circ(x, y, sz, c, 2.5);
    }
    const drip = (x, len) => under(`M${x - 6} 220 V${220 + len} a6 6 0 0 0 12 0 V220 Z`, 2.5) + fill(`M${x - 6} 218 V${220 + len} a6 6 0 0 0 12 0 V218 Z`, c);
    return `<defs>${radial('m', c, e)}</defs>` + drip(98, 22) + drip(150, 14) + circ(128, 128, 112, 'url(#m)', 10) + splat + gloss(0.16);
  }

  function citrusMedal(c, e) {
    let seg = '';
    for (let i = 0; i < 10; i++) {
      const [x, y] = polar(128, 128, 96, i * 36);
      seg += stroke(`M128 128 L${fmt(x)} ${fmt(y)}`, '#ffffff', 2.5, 'opacity="0.35"');
    }
    return `<defs>${radial('m', c, e)}</defs>` + circ(128, 128, 112, c, 10) + circ(128, 128, 103, '#fffbe6', 0) +
      `<circle cx="128" cy="128" r="97" fill="url(#m)" stroke="${INK}" stroke-width="3"/>` + seg + gloss(0.16);
  }

  function pawMedal(c, e) {
    let s = circleMedal(c, e, '#ffffff');
    for (let i = 0; i < 8; i++) {
      const [x, y] = polar(128, 128, 104, i * 45 + 22.5);
      s += circ(x, y + 1.5, 3.4, '#ffffff', 0, 'opacity="0.75"');
      for (const d of [-4, 0, 4]) s += circ(x + d, y - 3.5 - (d === 0 ? 1 : 0), 1.5, '#ffffff', 0, 'opacity="0.75"');
    }
    return s;
  }

  function laceMedal(c, e) {
    return scallopMedal(c, e, 22, '#ffffff', 0.56, '#f6c8d8');
  }

  // --- Shared bars ---------------------------------------------------------------------------------

  function stripedBar(cx, cy, big, base, stripe, gap = 18) {
    const [w, h] = barBox(big);
    const box = `M${cx - w / 2 + h / 2} ${cy - h / 2} H${cx + w / 2 - h / 2} A${h / 2} ${h / 2} 0 0 1 ${cx + w / 2 - h / 2} ${cy + h / 2} H${cx - w / 2 + h / 2} A${h / 2} ${h / 2} 0 0 1 ${cx - w / 2 + h / 2} ${cy - h / 2} Z`;
    let stripes = '';
    for (let x = cx - w / 2 - h; x < cx + w / 2 + h; x += gap) stripes += fill(P([[x, cy + h / 2], [x + h * 0.6, cy - h / 2], [x + h * 0.6 + gap / 2, cy - h / 2], [x + gap / 2, cy + h / 2]]), stripe);
    return fill(box, base) + clip(nid('sb'), box, stripes) + rect(cx - w / 2 + h * 0.4, cy - h / 2 + h * 0.16, w - h * 0.8, h * 0.2, h * 0.1, '#ffffff').replace('/>', ' opacity="0.45"/>') +
      ink(box, 7);
  }

  const ctx = { ...k, Q, PN, ellPath, under, clip, lin, nid, heartPath, pixelize, inPoly, stripedBar, neonRing, barBox, UNK, disc,
    scallopMedal, banigMedal, wreathMedal, checkerMedal, cardMedal, cloudMedal, pixelMedal, retroMedal, brassMedal, marbleMedal,
    dripMedal, basketMedal, snowcapMedal, lavaMedal, studMedal, jewelMedal, blockMedal, stickerMedal, citrusMedal, pawMedal, laceMedal };
  return { ...require('./packs_wave2_a.js')(ctx), ...require('./packs_wave2_b.js')(ctx) };
};
