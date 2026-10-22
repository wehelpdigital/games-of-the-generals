// Procedural arena ground. One shader, one pattern per arena (see ArenaLibrary "ground"):
// 0 polka dots, 1 lava, 2 grass + petals, 3 snow, 4 neon grid, 5 sand dunes, 6 seabed caustics,
// 7 candy stripes + sprinkles, 8 mossy stone tiles, 9 haunted soil + mist, 10 cloud tops,
// 11 woodblock sea (indigo with pale curling wave lines), 12 rice paddies (seedling rows in sky water,
// curving dikes), 13 street concrete (slabs, cracks, stains), 14 plaza bricks (herringbone with a
// rosette ring round the table), 15 floorboards with a round rug under the table, 16 moon regolith
// (craters lit from one side), 17 paved street strewn with red and gold paper bits.
// Unshaded with the shading baked in, so the toy look stays flat and cheap on WebGL 2.
shader_type spatial;
render_mode unshaded, cull_back;

uniform int pattern = 0;
uniform vec4 color_a : source_color = vec4(1.0, 0.85, 0.69, 1.0);
uniform vec4 color_b : source_color = vec4(1.0);
uniform vec4 color_c : source_color = vec4(1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.45, 0.1, 1.0);
uniform float glow_strength = 1.5;
uniform float scale = 1.0;
uniform float calm_radius = 6.8;  // Keeps busy features away from the board's edge.

varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

// A round dot of radius r (world units) in a jittered cell grid of size cell; returns coverage and id.
vec2 cell_dots(vec2 w, float cell, float r, float chance) {
	vec2 g = floor(w / cell);
	float h = hash(g);
	if (h > chance) {
		return vec2(0.0, h);
	}
	vec2 centre = (g + 0.25 + 0.5 * vec2(hash(g + 3.1), hash(g + 7.7))) * cell;
	float d = length(w - centre);
	return vec2(1.0 - smoothstep(r * 0.8, r, d), h);
}

void fragment() {
	vec2 w = world_xz;
	vec2 p = w * scale;
	float t = TIME;
	float calm = smoothstep(calm_radius, calm_radius + 3.0, length(w));
	vec3 col = color_a.rgb;

	if (pattern == 0) {
		vec2 q = w * 0.5;
		float d = min(length(fract(q) - 0.25), length(fract(q) - 0.75)) * 2.0;
		col = color_a.rgb * mix(0.94, 1.0, 1.0 - smoothstep(0.19, 0.23, d));
	} else if (pattern == 1) {
		float rock = fbm(p * 1.6);
		col = mix(color_a.rgb, color_b.rgb, smoothstep(0.3, 0.7, rock));
		float flow = fbm(p * 0.55 + vec2(t * 0.03, -t * 0.02));
		float crack = 1.0 - smoothstep(0.0, 0.03, abs(vnoise(p * 1.1 + 7.0) - 0.5));
		float pool = smoothstep(0.57, 0.62, flow);
		float pulse = 0.75 + 0.25 * sin(t * 1.7 + flow * 14.0);
		vec3 lava = mix(glow_color.rgb, vec3(1.0, 0.85, 0.35), smoothstep(0.62, 0.72, flow)) * glow_strength * pulse;
		float hot = max(crack * 0.85, pool) * calm;
		col = mix(col, lava, hot);
		col = mix(col, glow_color.rgb * 0.5, smoothstep(0.5, 0.57, flow) * (1.0 - pool) * calm * 0.6);
	} else if (pattern == 2) {
		col = mix(color_a.rgb, color_b.rgb, smoothstep(0.35, 0.7, fbm(p * 0.8)));
		vec2 petal = cell_dots(w, 0.7, 0.13, 0.3);
		col = mix(col, color_c.rgb, petal.x * calm);
	} else if (pattern == 3) {
		col = mix(color_a.rgb, color_b.rgb, smoothstep(0.35, 0.85, fbm(p * 0.6)) * 0.9);
		vec2 glint = cell_dots(w, 0.7, 0.05, 0.05);
		float twinkle = max(0.0, sin(t * 3.0 + glint.y * 60.0));
		col += vec3(0.6, 0.8, 1.0) * glint.x * twinkle;
	} else if (pattern == 4) {
		col = mix(color_a.rgb, color_b.rgb, fbm(p * 0.7) * 0.6);
		float puddle = smoothstep(0.6, 0.66, fbm(p * 0.35 + 4.0)) * calm;
		col = mix(col, color_b.rgb * 1.6, puddle * 0.5);
		vec2 g1 = abs(fract(w * 0.5) - 0.5);
		float line1 = 1.0 - smoothstep(0.0, 0.035, min(g1.x, g1.y));
		vec2 g2 = abs(fract(w / 6.0) - 0.5);
		float line2 = 1.0 - smoothstep(0.0, 0.012, min(g2.x, g2.y));
		float pulse = 0.7 + 0.3 * sin(t * 2.0 - length(w) * 0.6);
		col = mix(col, glow_color.rgb * glow_strength * pulse, line1 * 0.75);
		col = mix(col, color_c.rgb * glow_strength, line2);
	} else if (pattern == 5) {
		float warp = fbm(p * 0.35) * 6.0;
		float ripple = sin(w.x * 2.4 + w.y * 0.6 + warp) * 0.5 + 0.5;
		float dune = fbm(p * 0.12 + 2.0);
		col = mix(color_a.rgb, color_b.rgb, ripple * 0.35 + smoothstep(0.4, 0.75, dune) * 0.5);
	} else if (pattern == 6) {
		col = mix(color_a.rgb, color_b.rgb, smoothstep(0.35, 0.7, fbm(p * 0.9)));
		float c1 = abs(sin(w.x * 1.3 + sin(w.y * 0.9 + t * 0.8) * 1.6));
		float c2 = abs(sin(w.y * 1.2 + sin(w.x * 1.1 - t * 0.7) * 1.6));
		float caustic = (pow(1.0 - c1, 12.0) + pow(1.0 - c2, 12.0)) * (0.45 + 0.55 * calm);
		col += glow_color.rgb * glow_strength * caustic;
	} else if (pattern == 7) {
		float stripe = step(0.5, fract((w.x + w.y) * 0.18 + fbm(p * 0.2) * 0.4));
		col = mix(color_a.rgb, color_b.rgb, stripe);
		vec2 spr = cell_dots(w, 0.6, 0.075, 0.55);
		vec3 sprinkle = spr.y < 0.14 ? color_c.rgb : (spr.y < 0.28 ? glow_color.rgb : (spr.y < 0.42 ? vec3(0.45, 0.7, 1.0) : vec3(1.0)));
		col = mix(col, sprinkle, spr.x * calm);
	} else if (pattern == 8) {
		vec2 tw = w * 0.5;
		tw.x += step(1.0, mod(floor(tw.y), 2.0)) * 0.5;
		vec2 f = fract(tw);
		float grout = 1.0 - smoothstep(0.03, 0.06, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
		float shade = 0.88 + 0.12 * hash(floor(tw));
		col = color_a.rgb * shade;
		col = mix(col, color_b.rgb, smoothstep(0.5, 0.68, fbm(p * 0.9)) * 0.85);
		col = mix(col, color_c.rgb, grout);
	} else if (pattern == 9) {
		col = mix(color_a.rgb, color_b.rgb, smoothstep(0.3, 0.75, fbm(p * 0.9)));
		float mist = fbm(p * 0.35 + vec2(t * 0.05, t * 0.03));
		col = mix(col, color_c.rgb, smoothstep(0.48, 0.78, mist) * 0.55);
		vec2 shroom = cell_dots(w, 1.6, 0.09, 0.08);
		col = mix(col, glow_color.rgb * glow_strength, shroom.x * calm);
	} else if (pattern == 11) {
		// Woodblock sea: indigo swells banded light to dark, cut by pale wave lines that drift.
		float drift = t * 0.12;
		float band = p.y * 0.9 + sin(p.x * 0.55 + drift) * 0.9 + sin(p.x * 1.3 - drift * 1.4) * 0.25;
		float f = fract(band);
		col = mix(color_a.rgb, color_b.rgb, smoothstep(0.25, 0.85, f));
		float line = 1.0 - smoothstep(0.025, 0.06, abs(f - 0.5));
		col = mix(col, color_c.rgb, line * (0.5 + 0.5 * calm));
	} else if (pattern == 10) {
		float puff = fbm(p * 1.0 + vec2(t * 0.01, 0.0));
		col = mix(color_b.rgb, color_a.rgb, smoothstep(0.38, 0.62, puff));
		col = mix(col, color_c.rgb, (1.0 - smoothstep(0.2, 0.3, puff)) * 0.55 * calm);
	} else if (pattern == 12) {
		// Rice paddies: rows of rice curving along the hillside contours with sky-blue water
		// between them, earthen dikes between the fields, some fields freshly flooded and planted.
		vec2 q = w * scale;
		float contour = q.y + sin(q.x * 0.33) * 1.6 + sin(q.x * 0.11 + 1.3) * 3.0;
		float field = floor(contour * 0.09);
		float terrace = fract(contour * 0.09);
		float flooded = step(0.68, hash(vec2(field, 4.0)));
		float row = fract(contour * 2.3);
		float tuft = hash(vec2(floor(q.x * 2.6 + field * 3.0), floor(contour * 2.3)));
		col = mix(color_b.rgb, color_b.rgb * 1.12, smoothstep(0.45, 0.75, fbm(q * 0.35 + vec2(t * 0.02, 0.0))));
		float plant = (1.0 - smoothstep(0.62, 0.7, row)) * (flooded > 0.5 ? step(0.55, fract(q.x * 2.6)) * 0.85 : 1.0);
		vec3 green = color_a.rgb * (0.84 + 0.22 * tuft) * (0.92 + 0.08 * sin(row * 3.14));
		if (flooded > 0.5) {
			green = mix(color_a.rgb, vec3(1.0), 0.18);
		}
		float far = smoothstep(18.0, 36.0, length(w));
		col = mix(col, green, plant * (1.0 - far * 0.6));
		float dike = 1.0 - smoothstep(0.025, 0.05, abs(terrace - 0.5));
		col = mix(col, color_c.rgb * 0.72, (1.0 - smoothstep(0.05, 0.075, abs(terrace - 0.5))) * (1.0 - dike));
		col = mix(col, color_c.rgb, dike);
		vec2 glint = cell_dots(w, 1.1, 0.05, 0.08);
		col += glow_color.rgb * glow_strength * glint.x * max(0.0, sin(t * 2.2 + glint.y * 50.0)) * (1.0 - plant);
	} else if (pattern == 13) {
		// Street concrete: poured slabs with dark joints, hairline cracks and oil stains.
		vec2 q = w * 0.3;
		vec2 f = fract(q);
		float joint = 1.0 - smoothstep(0.012, 0.03, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
		col = mix(color_a.rgb, color_b.rgb, hash(floor(q)) * 0.6 + fbm(w * 1.4) * 0.4);
		col *= 0.94 + 0.08 * hash(floor(w * 9.0));
		float crack = 1.0 - smoothstep(0.0, 0.025, abs(fbm(w * 0.45 + 3.0) - 0.5));
		col = mix(col, color_c.rgb, crack * 0.55 * step(0.5, hash(floor(q) + 9.0)));
		float stain = smoothstep(0.62, 0.7, fbm(w * 0.25 + 11.0)) * calm;
		col = mix(col, color_c.rgb * 0.8, stain * 0.3);
		col = mix(col, color_c.rgb, joint * 0.8);
	} else if (pattern == 14) {
		// Plaza bricks: herringbone pavers, with a ring of contrasting bricks round the table.
		vec2 q = w * 1.6;
		float k = floor(q.x + q.y);
		vec2 g = mod(k, 2.0) < 1.0 ? q : q.yx;
		vec2 b = vec2(fract((g.x - g.y) * 0.5 + floor(k * 0.5) * 0.5), fract(g.x + g.y));
		float mortar = 1.0 - smoothstep(0.03, 0.07, min(min(b.x, 1.0 - b.x) * 2.0, min(b.y, 1.0 - b.y)));
		float shade = hash(floor(vec2(k, (g.x - g.y) * 0.5)));
		col = mix(color_a.rgb, color_b.rgb, shade);
		float r = length(w);
		float ring = step(9.6, r) * (1.0 - step(11.2, r));
		float inner = step(10.15, r) * (1.0 - step(10.65, r));
		col = mix(col, glow_color.rgb * (0.85 + 0.25 * shade), ring);
		col = mix(col, color_c.rgb * 1.6, inner * 0.7);
		col = mix(col, color_c.rgb, mortar);
	} else if (pattern == 15) {
		// Floorboards with a round braided rug under the table.
		vec2 q = vec2(w.x * 0.22, w.y * 0.85);
		float board = floor(q.y);
		float run = q.x + hash(vec2(board, 1.0)) * 7.0;
		float seam = 1.0 - smoothstep(0.02, 0.06, min(fract(q.y), 1.0 - fract(q.y)));
		float butt = 1.0 - smoothstep(0.004, 0.012, min(fract(run), 1.0 - fract(run)));
		float grain = fbm(vec2(w.x * 0.25, w.y * 3.0) + board * 7.0);
		col = mix(color_a.rgb, color_b.rgb, 0.35 * hash(vec2(floor(run), board)) + 0.4 * smoothstep(0.35, 0.7, grain));
		col = mix(col, color_b.rgb * 0.55, max(seam, butt));
		float r = length(w);
		float rug = 1.0 - smoothstep(13.0, 13.15, r);
		float band = fract(r * 0.55);
		vec3 rug_col = band < 0.33 ? color_c.rgb : (band < 0.66 ? glow_color.rgb : mix(color_c.rgb, vec3(1.0), 0.6));
		rug_col *= 0.9 + 0.1 * sin(atan(w.y, w.x) * 90.0 + r * 4.0);
		float fringe = (1.0 - smoothstep(13.15, 13.6, r)) * step(13.15, r) * step(0.5, fract(atan(w.y, w.x) * 48.0));
		col = mix(col, rug_col, rug);
		col = mix(col, mix(color_c.rgb, vec3(1.0), 0.5), fringe);
	} else if (pattern == 16) {
		// Moon regolith: grey dust, dark seas, craters lit from one side and scattered rocks.
		vec2 q = w * scale;
		col = mix(color_a.rgb, color_b.rgb, smoothstep(0.42, 0.72, fbm(q * 0.25)) * 0.8);
		col *= 0.92 + 0.12 * fbm(q * 2.5);
		for (int i = 0; i < 2; i++) {
			float cell = i == 0 ? 7.0 : 2.6;
			vec2 g = floor(q / cell);
			vec2 c = (g + 0.3 + 0.4 * vec2(hash(g + 1.7), hash(g + 5.3))) * cell;
			float rad = cell * (0.18 + 0.2 * hash(g + 9.1));
			vec2 o = q - c;
			float d = length(o) / rad;
			float lit = dot(normalize(o + 0.0001), normalize(vec2(-0.7, -0.7)));
			float on = step(hash(g + 2.9), 0.55) * (i == 0 ? calm : 1.0);
			col = mix(col, col * (0.72 - 0.25 * lit * d), (1.0 - step(1.0, d)) * on);
			col = mix(col, col * (1.0 + 0.25 * lit), step(1.0, d) * (1.0 - step(1.25, d)) * on);
		}
		vec2 rock = cell_dots(w, 0.8, 0.07, 0.12);
		col = mix(col, color_c.rgb, rock.x * calm);
	} else if (pattern == 17) {
		// Paved street: cut stones in a running bond, strewn with red and gold paper bits.
		vec2 q = vec2(w.x * 0.8, w.y * 1.4);
		q.x += step(1.0, mod(floor(q.y), 2.0)) * 0.5;
		vec2 f = fract(q);
		float grout = 1.0 - smoothstep(0.03, 0.06, min(min(f.x, 1.0 - f.x) * 0.6, min(f.y, 1.0 - f.y)));
		col = mix(color_a.rgb, color_b.rgb, hash(floor(q)) * 0.7) * (0.93 + 0.1 * fbm(w * 2.0));
		col = mix(col, color_c.rgb, grout);
		vec2 g = floor(w / 0.45);
		vec2 c = (g + 0.2 + 0.6 * vec2(hash(g + 3.3), hash(g + 7.1))) * 0.45;
		vec2 o = w - c;
		float a = hash(g + 1.1) * 6.283;
		vec2 ro = vec2(cos(a) * o.x - sin(a) * o.y, sin(a) * o.x + cos(a) * o.y);
		float bit = step(abs(ro.x), 0.07) * step(abs(ro.y), 0.035) * step(hash(g + 5.5), 0.45) * calm;
		col = mix(col, hash(g + 8.8) < 0.8 ? glow_color.rgb : vec3(1.0, 0.82, 0.25), bit);
	}
	ALBEDO = col;
}
