class_name AuraFX
extends RefCounted
## Auras: a persistent effect around every piece of one side, visible to both players. Each aura
## is a pulsing glow ring on the stand plus a handful of particles (at most 8 per piece) drawn with
## FxTextures / FxSprites sprites, so 60+ auras stay cheap on mobile WebGL. The aura node is a
## child of the piece's rig, so it follows lifts and slides and disappears with the piece.
## Richer auras add one or two parts, each a single draw call driven by a shared shader (no
## scripts, no per-frame CPU work): "orbits" (sprites circling the piece), a "column" (a cylinder,
## cone or dome of light), a "halo" (a ring floating over the piece) or a patterned, turning
## ground ring. Every ring, orbit and column shares one shader per blend mode, so the web build
## compiles at most six aura shaders however many auras exist.
##
## Style keys: glow (ring colour), glow_mix (darken instead of add), ring_shape (FxTextures or
## FxSprites pattern), ring_size, ring_alpha, ring_spin / ring_rock / ring_bob / ring_throb /
## ring_steady (ring motion), shape, colors (over life), additive, amount, lifetime, size, rise
## (speed range), gravity, radius, height, spin, rainbow, flicker, emit (ring/above/point/flat),
## dir, spread, upright, curve, palette, particles (extra emitters), orbits, column, halo (see the
## sections below).

const NONE := "none"

const STYLES := {
	"none": {"name": "No aura", "rarity": "common", "collection": "classics", "desc": "Just your pieces.",
		"swatch": [Color("e9e4f5"), Color("c9c2dd")]},
	"aura_flame": {"name": "Fire", "rarity": "rare", "collection": "lava_fire", "desc": "Cartoon flames lick up around every piece.",
		"swatch": [Color("ffd23f"), Color("ff7a1a"), Color("e8341c")],
		"glow": Color("ff6a1a"), "shape": "flame", "colors": [Color("ffe14d"), Color("ff8a1f"), Color("ff3d1f")],
		"additive": false, "amount": 8, "lifetime": 0.75, "size": 0.34, "rise": Vector2(0.35, 0.65), "gravity": 0.5,
		"radius": 0.44, "height": 0.06},
	"aura_ghostly": {"name": "Ghostly", "rarity": "epic", "collection": "spooky", "desc": "Pale wisps of mist and a cold, eerie glow.",
		"swatch": [Color("eef6ff"), Color("b8d4ff"), Color("7f9cd6")],
		"glow": Color("b8dcff"), "shape": "puff", "colors": [Color("f2f8ff", 0.0), Color("dcebff", 0.55), Color("a9c4f0", 0.0)],
		"additive": true, "amount": 8, "lifetime": 2.2, "size": 0.47, "rise": Vector2(0.08, 0.22), "gravity": 0.04,
		"radius": 0.4, "height": 0.1, "spin": 25.0},
	"aura_neon": {"name": "Neon", "rarity": "epic", "collection": "cyber_neon", "desc": "A crisp neon ring that scans up and down your pieces.",
		"swatch": [Color("ff2bd6"), Color("2ef6ff"), Color("1a0f33")],
		"glow": Color("ff2bd6"), "ring_shape": "ring", "ring_boost": 2.4, "scan": 0.7, "shape": "sparkle",
		"colors": [Color("ffffff"), Color("ff8ff0"), Color("ff2bd6")],
		"additive": true, "amount": 4, "lifetime": 0.9, "size": 0.16, "rise": Vector2(0.1, 0.3), "gravity": 0.0,
		"radius": 0.48, "height": 0.3},
	"aura_frost": {"name": "Frost", "rarity": "rare", "collection": "ice_snow", "desc": "Snowflakes drift around an icy ring.",
		"swatch": [Color("e6faff"), Color("9ee6ff"), Color("4fb3ff")],
		"glow": Color("8fe6ff"), "shape": "snowflake", "colors": [Color("ffffff"), Color("c8f2ff"), Color("8fd8ff")],
		"additive": false, "amount": 7, "lifetime": 2.2, "size": 0.18, "rise": Vector2(0.05, 0.2), "gravity": -0.05,
		"radius": 0.48, "height": 0.6, "spin": 90.0},
	"aura_lightning": {"name": "Lightning", "rarity": "epic", "collection": "sky_weather", "desc": "Crackling electric arcs.",
		"swatch": [Color("fffbd1"), Color("6fd3ff"), Color("3a5bff")],
		"glow": Color("5fc8ff"), "shape": "bolt", "colors": [Color("ffffff"), Color("aee9ff"), Color("4fa8ff")],
		"additive": true, "amount": 5, "lifetime": 0.22, "size": 0.42, "rise": Vector2(0.0, 0.05), "gravity": 0.0,
		"radius": 0.46, "height": 0.4, "flicker": true},
	"aura_holy_light": {"name": "Holy Light", "rarity": "epic", "collection": "greek_gods", "desc": "A warm golden glow with rising sparkles.",
		"swatch": [Color("fffbe6"), Color("ffe58a"), Color("ffc93c")],
		"glow": Color("ffe58a"), "shape": "sparkle", "colors": [Color("ffffff"), Color("fff1b0"), Color("ffd24a")],
		"additive": true, "amount": 7, "lifetime": 1.6, "size": 0.21, "rise": Vector2(0.25, 0.5), "gravity": 0.0,
		"radius": 0.38, "height": 0.1},
	"aura_shadow_smoke": {"name": "Shadow Smoke", "rarity": "epic", "collection": "ninja_clan", "desc": "Dark smoke curls around your army.",
		"swatch": [Color("2a2236"), Color("5a3d7a"), Color("8b5cff")],
		"glow": Color("3b2a5a"), "glow_mix": true, "shape": "puff", "colors": [Color("4a3a66", 0.75), Color("2a2236", 0.6), Color("120e1a", 0.3)],
		"additive": false, "amount": 7, "lifetime": 1.8, "size": 0.42, "rise": Vector2(0.1, 0.3), "gravity": 0.08,
		"radius": 0.44, "height": 0.08, "spin": 40.0},
	"aura_sakura": {"name": "Sakura Petals", "rarity": "rare", "collection": "sakura_blossom", "desc": "Cherry-blossom petals swirl down.",
		"swatch": [Color("ffe3ee"), Color("ff9ec7"), Color("ff6f9f")],
		"glow": Color("ff9ec7"), "shape": "petal", "colors": [Color("ffe3ee"), Color("ffb3d1"), Color("ff8fb8")],
		"additive": false, "amount": 7, "lifetime": 2.0, "size": 0.17, "rise": Vector2(0.0, 0.15), "gravity": -0.12,
		"radius": 0.5, "height": 0.75, "spin": 160.0},
	"aura_galaxy": {"name": "Galaxy", "rarity": "legendary", "collection": "space_opera", "desc": "A swirl of tiny stars and nebula light.",
		"swatch": [Color("1b1440"), Color("5d7bff"), Color("b05cff"), Color("ffffff")],
		"glow": Color("8a6bff"), "shape": "star", "colors": [Color("ffffff"), Color("c9b8ff"), Color("6f8bff")],
		"additive": true, "amount": 8, "lifetime": 1.8, "size": 0.16, "rise": Vector2(0.05, 0.25), "gravity": 0.05,
		"radius": 0.5, "height": 0.4, "spin": 120.0, "rainbow_ring": 0.35},
	"aura_toxic": {"name": "Toxic", "rarity": "rare", "collection": "zombie_outbreak", "desc": "Bubbling green fumes.",
		"swatch": [Color("d4ff3a"), Color("7ddc3a"), Color("3a8a1f")],
		"glow": Color("9cff3a"), "shape": "bubble", "colors": [Color("eaff9a"), Color("9cff3a"), Color("4fc41a")],
		"additive": true, "amount": 7, "lifetime": 1.4, "size": 0.2, "rise": Vector2(0.25, 0.5), "gravity": 0.1,
		"radius": 0.4, "height": 0.06},
	"aura_rainbow": {"name": "Rainbow", "rarity": "legendary", "collection": "cute_candy", "desc": "A colour-cycling ring with rainbow sparkles.",
		"swatch": [Color("ff4d6d"), Color("ffd23f"), Color("4dffb0"), Color("6f8bff")],
		"glow": Color("ffffff"), "shape": "sparkle", "colors": [Color("ffffff"), Color("ffffff"), Color("ffffff")],
		"additive": true, "amount": 8, "lifetime": 1.4, "size": 0.2, "rise": Vector2(0.2, 0.45), "gravity": 0.0,
		"radius": 0.42, "height": 0.1, "rainbow": true, "rainbow_ring": 1.0},
	"aura_hearts": {"name": "Hearts", "rarity": "common", "collection": "cute_candy", "desc": "Little hearts float up. Aww.",
		"swatch": [Color("ffd1e1"), Color("ff6f9f"), Color("ff3b6e")],
		"glow": Color("ff6f9f"), "shape": "heart", "colors": [Color("ffc2d8"), Color("ff6f9f"), Color("ff3b6e")],
		"additive": false, "amount": 6, "lifetime": 1.6, "size": 0.18, "rise": Vector2(0.25, 0.45), "gravity": 0.0,
		"radius": 0.38, "height": 0.15},
	"aura_music": {"name": "Rhythm", "rarity": "rare", "collection": "concert_stage", "desc": "Music notes bounce around your pieces.",
		"swatch": [Color("ffffff"), Color("7fd6ff"), Color("b05cff")],
		"glow": Color("7fd6ff"), "shape": "note", "colors": [Color("ffffff"), Color("b8e6ff"), Color("c9a0ff")],
		"additive": false, "amount": 5, "lifetime": 1.6, "size": 0.21, "rise": Vector2(0.25, 0.45), "gravity": 0.0,
		"radius": 0.46, "height": 0.2, "spin": 30.0},
	"aura_witch_wisps": {"name": "Witch's Wisps", "rarity": "epic", "season": "halloween", "desc": "Green and purple witch-fire flickers around every piece.",
		"swatch": [Color("7dff5a"), Color("8b5cf6"), Color("2b1740")],
		"glow": Color("7dff5a"), "shape": "flame", "colors": [Color("d8ff8a"), Color("7dff5a"), Color("8b5cf6")],
		"additive": false, "amount": 8, "lifetime": 0.85, "size": 0.3, "rise": Vector2(0.3, 0.6), "gravity": 0.45,
		"radius": 0.44, "height": 0.06},
	"aura_love_hearts": {"name": "Lovestruck", "rarity": "rare", "season": "valentines", "desc": "Little hearts float up around every piece.",
		"swatch": [Color("ffe3ec"), Color("ff7aa0"), Color("ff2f5f")],
		"glow": Color("ff4f7b"), "shape": "heart", "colors": [Color("ffe3ec"), Color("ff7aa0"), Color("ff2f5f")],
		"additive": false, "amount": 6, "lifetime": 1.6, "size": 0.22, "rise": Vector2(0.2, 0.4), "gravity": 0.0,
		"radius": 0.42, "height": 0.2},
	"aura_sunburst": {"name": "Sunburst", "rarity": "epic", "season": "kalayaan", "desc": "Golden little suns rise around your pieces.",
		"swatch": [Color("fff6c8"), Color("fcd116"), Color("ffb020")],
		"glow": Color("fcd116"), "shape": "sun", "colors": [Color("fff6c8"), Color("fcd116"), Color("ffb020")],
		"additive": false, "amount": 5, "lifetime": 1.8, "size": 0.26, "rise": Vector2(0.15, 0.3), "gravity": 0.0,
		"radius": 0.42, "height": 0.25, "spin": 60.0},
	"aura_lucky_coins": {"name": "Lucky Coins", "rarity": "rare", "season": "lunar_new_year", "desc": "Gold coins spin up around your pieces for good fortune.",
		"swatch": [Color("fff1b0"), Color("ffcf3f"), Color("d62828")],
		"glow": Color("ffcf3f"), "shape": "coin", "colors": [Color("fff1b0"), Color("ffcf3f"), Color("d4a017")],
		"additive": false, "amount": 6, "lifetime": 1.4, "size": 0.2, "rise": Vector2(0.3, 0.5), "gravity": -0.2,
		"radius": 0.42, "height": 0.15, "spin": 220.0},
	"aura_sea_spray": {"name": "Sea Spray", "rarity": "rare", "collection": "great_wave", "desc": "Foam bubbles froth up around your pieces.",
		"swatch": [Color("ffffff"), Color("c8f2ff"), Color("7fc8ef")],
		"glow": Color("9fd8ff"), "shape": "bubble", "colors": [Color("ffffff"), Color("c8f2ff"), Color("7fc8ef")],
		"additive": false, "amount": 7, "lifetime": 1.4, "size": 0.2, "rise": Vector2(0.2, 0.45), "gravity": 0.1,
		"radius": 0.46, "height": 0.05},
	"aura_treasure_glint": {"name": "Treasure Glint", "rarity": "rare", "collection": "treasure_seas", "desc": "Gold doubloons tumble around a golden ring.",
		"swatch": [Color("fff1b0"), Color("ffcf3f"), Color("d4a017")],
		"glow": Color("ffcf3f"), "shape": "coin", "colors": [Color("fff1b0"), Color("ffcf3f"), Color("d4a017")],
		"additive": false, "amount": 6, "lifetime": 1.6, "size": 0.17, "rise": Vector2(0.2, 0.4), "gravity": 0.3,
		"radius": 0.44, "height": 0.2, "spin": 180.0},
	"aura_ink_brush": {"name": "Ink Brush", "rarity": "epic", "collection": "samurai_ronin", "desc": "Wisps of sumi ink curl around your pieces.",
		"swatch": [Color("1d1736", 0.0), Color("1d1736", 0.7), Color("3a3560", 0.0)],
		"glow": Color("2a2350"), "shape": "puff", "colors": [Color("1d1736", 0.0), Color("1d1736", 0.7), Color("3a3560", 0.0)],
		"additive": false, "amount": 7, "lifetime": 1.8, "size": 0.4, "rise": Vector2(0.1, 0.25), "gravity": 0.0,
		"radius": 0.42, "height": 0.05, "spin": 30.0, "glow_mix": true},
	"aura_shadow_wisps": {"name": "Shadow Wisps", "rarity": "rare", "collection": "ninja_clan", "desc": "Shadows gather and curl around every piece.",
		"swatch": [Color("3a2f6a", 0.0), Color("2a2350", 0.6), Color("1a1438", 0.0)],
		"glow": Color("6a5acd"), "shape": "puff", "colors": [Color("3a2f6a", 0.0), Color("2a2350", 0.6), Color("1a1438", 0.0)],
		"additive": false, "amount": 8, "lifetime": 1.6, "size": 0.36, "rise": Vector2(0.15, 0.3), "gravity": 0.0,
		"radius": 0.42, "height": 0.05, "spin": 40.0},
	"aura_power_core": {"name": "Power Core", "rarity": "epic", "collection": "giant_robots", "desc": "A pulsing cyan core ring that throws sparks.",
		"swatch": [Color("ffffff"), Color("aef9ff"), Color("3ad6ff")],
		"glow": Color("3ad6ff"), "ring_shape": "ring", "ring_boost": 2.0, "shape": "sparkle", "colors": [Color("ffffff"), Color("aef9ff"), Color("3ad6ff")],
		"additive": true, "amount": 6, "lifetime": 0.8, "size": 0.16, "rise": Vector2(0.2, 0.5), "gravity": 0.0,
		"radius": 0.44, "height": 0.15, "flicker": true},
	"aura_rubble_dust": {"name": "Rubble Dust", "rarity": "rare", "collection": "kaiju_attack", "desc": "Bits of rubble rattle around, as if something huge is coming.",
		"swatch": [Color("d8c8a8"), Color("a89878"), Color("786848")],
		"glow": Color("c8a070"), "shape": "square", "colors": [Color("d8c8a8"), Color("a89878"), Color("786848")],
		"additive": false, "amount": 6, "lifetime": 1.0, "size": 0.1, "rise": Vector2(0.3, 0.6), "gravity": 1.2,
		"radius": 0.44, "height": 0.05, "spin": 240.0},
	"aura_shield_bubble": {"name": "Deflector Shield", "rarity": "epic", "collection": "space_opera", "desc": "A shimmering blue shield ring scans your pieces.",
		"swatch": [Color("ffffff"), Color("c8f2ff"), Color("6a8aff")],
		"glow": Color("3ad6ff"), "ring_shape": "ring", "ring_boost": 1.8, "scan": 0.5, "shape": "sparkle", "colors": [Color("ffffff"), Color("c8f2ff"), Color("6a8aff")],
		"additive": true, "amount": 4, "lifetime": 1.0, "size": 0.14, "rise": Vector2(0.1, 0.3), "gravity": 0.0,
		"radius": 0.5, "height": 0.3},
	"aura_sunset_haze": {"name": "Sunset Haze", "rarity": "rare", "collection": "synthwave", "desc": "Glowing dots in sunset orange, pink and violet.",
		"swatch": [Color("ffb020"), Color("ff4fa8"), Color("8a2bd6")],
		"glow": Color("ff4fa8"), "shape": "dot", "colors": [Color("ffb020"), Color("ff4fa8"), Color("8a2bd6")],
		"additive": true, "amount": 6, "lifetime": 1.2, "size": 0.14, "rise": Vector2(0.2, 0.4), "gravity": 0.0,
		"radius": 0.44, "height": 0.1},
	"aura_pixel_hearts": {"name": "Extra Lives", "rarity": "common", "collection": "arcade_8bit", "desc": "Pixel hearts pop up, one life at a time.",
		"swatch": [Color("ffffff"), Color("ff8aa0"), Color("ff4d6d")],
		"glow": Color("ff4d6d"), "shape": "heart", "colors": [Color("ffffff"), Color("ff8aa0"), Color("ff4d6d")],
		"additive": false, "amount": 4, "lifetime": 1.2, "size": 0.18, "rise": Vector2(0.3, 0.5), "gravity": 0.0,
		"radius": 0.42, "height": 0.25, "flicker": true},
	"aura_dust_devil": {"name": "Dust Devil", "rarity": "common", "collection": "wild_west", "desc": "Little whirls of desert dust.",
		"swatch": [Color("e8d0a0", 0.0), Color("d8b880", 0.7), Color("b8945a", 0.0)],
		"glow": Color("d8a868"), "shape": "puff", "colors": [Color("e8d0a0", 0.0), Color("d8b880", 0.7), Color("b8945a", 0.0)],
		"additive": false, "amount": 7, "lifetime": 1.2, "size": 0.3, "rise": Vector2(0.15, 0.3), "gravity": 0.0,
		"radius": 0.44, "height": 0.05, "spin": 120.0},
	"aura_clockwork": {"name": "Clockwork", "rarity": "epic", "collection": "steampunk", "desc": "Brass cogs turn slowly around your pieces.",
		"swatch": [Color("ffe0a0"), Color("e8b850"), Color("a8742a")],
		"glow": Color("e8b850"), "shape": "gear", "colors": [Color("ffe0a0"), Color("e8b850"), Color("a8742a")],
		"additive": false, "amount": 5, "lifetime": 2.0, "size": 0.22, "rise": Vector2(0.1, 0.25), "gravity": 0.0,
		"radius": 0.46, "height": 0.15, "spin": 90.0},
	"aura_frost_rune": {"name": "Rune Frost", "rarity": "rare", "collection": "norse_vikings", "desc": "Glowing runes rise from an icy ring.",
		"swatch": [Color("ffffff"), Color("c8f2ff"), Color("7fc8ef")],
		"glow": Color("9fd8ff"), "shape": "rune", "colors": [Color("ffffff"), Color("c8f2ff"), Color("7fc8ef")],
		"additive": true, "amount": 5, "lifetime": 1.6, "size": 0.2, "rise": Vector2(0.15, 0.3), "gravity": 0.0,
		"radius": 0.44, "height": 0.1},
	"aura_scarab_gold": {"name": "Sun Disc", "rarity": "epic", "collection": "ancient_egypt", "desc": "Golden sun discs rise on a ring of gold.",
		"swatch": [Color("fff1b0"), Color("ffcf3f"), Color("e0a520")],
		"glow": Color("ffcf3f"), "shape": "sun", "colors": [Color("fff1b0"), Color("ffcf3f"), Color("e0a520")],
		"additive": false, "amount": 5, "lifetime": 1.6, "size": 0.18, "rise": Vector2(0.15, 0.3), "gravity": 0.0,
		"radius": 0.44, "height": 0.1, "spin": 60.0},
	"aura_divine_light": {"name": "Divine Light", "rarity": "epic", "collection": "greek_gods", "desc": "Golden sparks and a halo of light.",
		"swatch": [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")],
		"glow": Color("fff1b0"), "shape": "sparkle", "colors": [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")],
		"additive": true, "amount": 7, "lifetime": 1.0, "size": 0.2, "rise": Vector2(0.3, 0.6), "gravity": 0.0,
		"radius": 0.42, "height": 0.1},
	"aura_diwata_glow": {"name": "Diwata's Glow", "rarity": "epic", "collection": "philippine_myths", "desc": "Forest-spirit lights drift around your pieces.",
		"swatch": [Color("ffffff"), Color("e8ffa0"), Color("9be15d")],
		"glow": Color("c8ff6a"), "shape": "dot", "colors": [Color("ffffff"), Color("e8ffa0"), Color("9be15d")],
		"additive": true, "amount": 8, "lifetime": 2.0, "size": 0.12, "rise": Vector2(0.05, 0.2), "gravity": 0.0,
		"radius": 0.5, "height": 0.2, "flicker": true},
	"aura_hero_glow": {"name": "Hero Shine", "rarity": "rare", "collection": "comic_hero", "desc": "Comic-book stars pop around your pieces.",
		"swatch": [Color("ffffff"), Color("ffe14d"), Color("ff9f1c")],
		"glow": Color("ffd23f"), "shape": "star", "colors": [Color("ffffff"), Color("ffe14d"), Color("ff9f1c")],
		"additive": false, "amount": 5, "lifetime": 0.9, "size": 0.2, "rise": Vector2(0.3, 0.6), "gravity": 0.0,
		"radius": 0.42, "height": 0.15, "spin": 180.0},
	"aura_stench_cloud": {"name": "Stench Cloud", "rarity": "rare", "collection": "zombie_outbreak", "desc": "A green, smelly haze. Hold your nose.",
		"swatch": [Color("c8ff6a", 0.0), Color("9be15d", 0.6), Color("5a8a2a", 0.0)],
		"glow": Color("9be15d"), "shape": "puff", "colors": [Color("c8ff6a", 0.0), Color("9be15d", 0.6), Color("5a8a2a", 0.0)],
		"additive": false, "amount": 7, "lifetime": 1.8, "size": 0.36, "rise": Vector2(0.1, 0.25), "gravity": 0.0,
		"radius": 0.42, "height": 0.05, "spin": 30.0, "glow_mix": true},
	"aura_wish_sparkles": {"name": "Wish Sparkles", "rarity": "rare", "collection": "magical_sparkle", "desc": "Pastel stars twinkle around your pieces.",
		"swatch": [Color("ffffff"), Color("ffc2e0"), Color("b84dff")],
		"glow": Color("ff8ec0"), "shape": "star", "colors": [Color("ffffff"), Color("ffc2e0"), Color("b84dff")],
		"additive": true, "amount": 7, "lifetime": 1.2, "size": 0.18, "rise": Vector2(0.15, 0.35), "gravity": 0.0,
		"radius": 0.44, "height": 0.1, "spin": 120.0},
	"aura_light_sticks": {"name": "Encore", "rarity": "epic", "collection": "concert_stage", "desc": "A pulsing violet ring that scans to the beat.",
		"swatch": [Color("ffffff"), Color("ff8ff0"), Color("b84dff")],
		"glow": Color("b84dff"), "ring_shape": "ring", "ring_boost": 2.2, "scan": 0.9, "shape": "note", "colors": [Color("ffffff"), Color("ff8ff0"), Color("b84dff")],
		"additive": false, "amount": 4, "lifetime": 1.2, "size": 0.18, "rise": Vector2(0.2, 0.4), "gravity": 0.0,
		"radius": 0.48, "height": 0.2},
	"aura_spray_mist": {"name": "Spray Mist", "rarity": "rare", "collection": "street_graffiti", "desc": "A rainbow mist of spray paint.",
		"swatch": [Color("ffffff"), Color("ffffff"), Color("ffffff")],
		"glow": Color("ff6a1a"), "shape": "dot", "colors": [Color("ffffff"), Color("ffffff"), Color("ffffff")],
		"additive": false, "amount": 8, "lifetime": 1.0, "size": 0.12, "rise": Vector2(0.2, 0.4), "gravity": 0.0,
		"radius": 0.44, "height": 0.1, "rainbow": true},
	"aura_enchanted": {"name": "Enchanted", "rarity": "rare", "collection": "fantasy_kingdom", "desc": "A violet enchantment glitters around your pieces.",
		"swatch": [Color("ffffff"), Color("d6c2ff"), Color("8a5cff")],
		"glow": Color("8b5cf6"), "shape": "sparkle", "colors": [Color("ffffff"), Color("d6c2ff"), Color("8a5cff")],
		"additive": true, "amount": 7, "lifetime": 1.2, "size": 0.18, "rise": Vector2(0.2, 0.4), "gravity": 0.0,
		"radius": 0.44, "height": 0.1},
	# --- Wave 2: orbiters, columns, halos and ground patterns -------------------------------------
	"aura_atomic": {"name": "Atomic Orbit", "rarity": "epic", "collection": "cyber_neon", "desc": "Three electrons whirl around every piece on tilted orbits.",
		"swatch": [Color("e8fbff"), Color("3ad6ff"), Color("1a2a5a")],
		"glow": Color("3ad6ff"),
		"orbits": [
			{"sprite": "dot", "count": 90, "groups": 3, "yaws": [0.0, 2.094, 4.189], "tilt": 1.15, "radius": 0.5, "height": 0.42,
				"speed": 0.55, "size": 0.04, "colors": [Color("1fa8e0", 0.75)]},
			{"sprite": "orb", "count": 3, "groups": 3, "yaws": [0.0, 2.094, 4.189], "group_phase": 2.1, "tilt": 1.15, "radius": 0.5,
				"height": 0.42, "speed": 0.55, "size": 0.13, "colors": [Color("6fe8ff")]},
		]},
	"aura_twin_moons": {"name": "Twin Moons", "rarity": "rare", "collection": "space_opera", "desc": "Two little moons circle your pieces under twinkling stars.",
		"swatch": [Color("fff3b8"), Color("c9b8ff"), Color("2a2160")],
		"glow": Color("b8a6ff"),
		"orbits": [{"sprite": "moon", "count": 2, "radius": 0.52, "height": 0.52, "speed": 0.16, "tilt": 0.25, "bob": 0.05, "size": 0.24}],
		"shape": "star", "colors": [Color("ffffff"), Color("e9e2ff"), Color("b8a6ff")], "additive": true, "amount": 4, "lifetime": 1.6,
		"size": 0.1, "rise": Vector2(0.02, 0.08), "radius": 0.5, "height": 0.4, "flicker": true},
	"aura_shuriken_storm": {"name": "Shuriken Storm", "rarity": "epic", "collection": "ninja_clan", "desc": "Four spinning shuriken whip around every piece.",
		"swatch": [Color("eef1f8"), Color("a9b2c8"), Color("3a2f6a")],
		"glow": Color("6a5acd"),
		"orbits": [{"sprite": "shuriken", "count": 4, "radius": 0.52, "height": 0.32, "speed": 0.85, "spin": 16.0, "tilt": 0.12, "size": 0.2}],
		"shape": "puff", "colors": [Color("6a5a8a", 0.0), Color("4a4070", 0.45), Color("2a2350", 0.0)], "amount": 4, "lifetime": 1.2,
		"size": 0.3, "rise": Vector2(0.05, 0.15), "radius": 0.46, "height": 0.08, "spin": 40.0},
	"aura_busy_bees": {"name": "Busy Bees", "rarity": "common", "collection": "nature_garden", "desc": "A little team of bees buzzes around your pieces.",
		"swatch": [Color("ffd23f"), Color("1d1736"), Color("ffffff")],
		"glow": Color("ffd23f"),
		"orbits": [{"sprite": "bee", "count": 3, "spacing": 1.1, "radius": 0.5, "height": 0.6, "speed": 0.32, "align": true, "bob": 0.08,
			"bob_rate": 5.0, "wander": 0.18, "size": 0.2}],
		"shape": "dot", "colors": [Color("fff6c8"), Color("ffd23f"), Color("ffb020")], "amount": 4, "lifetime": 1.6, "size": 0.06,
		"rise": Vector2(0.05, 0.15), "radius": 0.45, "height": 0.3, "flicker": true},
	"aura_koi_pond": {"name": "Koi Pond", "rarity": "epic", "collection": "great_wave", "desc": "Two koi swim round your pieces in a ripple of water.",
		"swatch": [Color("ff8a3a"), Color("ffffff"), Color("2a6ad6")],
		"glow": Color("4fb3ff"),
		"orbits": [{"sprite": "koi_fish", "count": 2, "radius": 0.6, "height": 0.03, "speed": 0.2, "flat": true, "wander": 0.08, "size": 0.38,
			"colors": [Color("ffffff"), Color("ffe6b0")]}],
		"shape": "ring", "emit": "flat", "colors": [Color("dff4ff", 0.8), Color("9fd8ff", 0.5), Color("7fc8ef")], "amount": 3, "lifetime": 1.8,
		"size": 1.2, "height": 0.02},
	"aura_paper_cranes": {"name": "Paper Cranes", "rarity": "rare", "collection": "sakura_blossom", "desc": "Folded paper cranes glide in circles over your pieces.",
		"swatch": [Color("ffffff"), Color("ffe3ee"), Color("ff6f9f")],
		"glow": Color("ff9ec7"),
		"orbits": [{"sprite": "crane", "count": 3, "radius": 0.52, "height": 0.66, "speed": 0.18, "align": true, "bob": 0.06, "bob_rate": 1.6, "size": 0.25}],
		"shape": "petal", "colors": [Color("ffe3ee"), Color("ffb3d1"), Color("ff8fb8")], "amount": 3, "lifetime": 2.0, "size": 0.12,
		"rise": Vector2(0.0, 0.1), "gravity": -0.1, "radius": 0.5, "height": 0.7, "spin": 160.0},
	"aura_parol": {"name": "Parol Glow", "rarity": "epic", "season": "christmas", "desc": "A shining parol star lantern hangs over every piece.",
		"swatch": [Color("ffd23f"), Color("e8344e"), Color("ff9a2e")],
		"glow": Color("ffcf3f"), "ring_boost": 1.2,
		"orbits": [{"sprite": "parol", "count": 1, "radius": 0.0, "height": 1.04, "speed": 0.0, "bob": 0.04, "bob_rate": 1.6, "rock": 0.15, "size": 0.3}],
		"shape": "sparkle", "colors": [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")], "additive": true, "amount": 5, "lifetime": 1.2,
		"size": 0.12, "rise": Vector2(0.0, 0.1), "emit": "point", "radius": 0.28, "height": 1.02, "flicker": true},
	"aura_sampaguita": {"name": "Sampaguita Garland", "rarity": "rare", "collection": "pinoy_life", "desc": "A garland of sampaguita flowers turns slowly around each piece.",
		"swatch": [Color("ffffff"), Color("e6efa0"), Color("7fbf5a")],
		"glow": Color("e8f7c8"),
		"orbits": [{"sprite": "sampaguita", "count": 8, "radius": 0.5, "height": 0.14, "speed": 0.05, "bob": 0.02, "bob_rate": 1.4, "size": 0.18}],
		"shape": "petal_white", "colors": [Color("ffffff"), Color("ffffff"), Color("f2f6e0")], "amount": 3, "lifetime": 2.2, "size": 0.08,
		"rise": Vector2(0.0, 0.05), "gravity": -0.12, "emit": "above", "radius": 0.45, "height": 0.9, "spin": 120.0},
	"aura_arcane_circle": {"name": "Arcane Circle", "rarity": "epic", "collection": "fantasy_kingdom", "desc": "A glowing magic circle turns beneath every piece.",
		"swatch": [Color("ffffff"), Color("c9a0ff"), Color("6a32b8")],
		"glow": Color("b07cff"), "ring_shape": "magic_circle", "ring_size": 1.5, "ring_spin": 0.5, "ring_boost": 1.5, "ring_steady": 0.5,
		"shape": "rune", "colors": [Color("ffffff"), Color("d6c2ff"), Color("8a5cff")], "additive": true, "amount": 4, "lifetime": 1.5,
		"size": 0.16, "rise": Vector2(0.15, 0.3), "radius": 0.6, "height": 0.05, "upright": true},
	"aura_compass_rose": {"name": "Compass Rose", "rarity": "rare", "collection": "treasure_seas", "desc": "Every piece stands on a compass rose whose needle swings to find north.",
		"swatch": [Color("ffcf3f"), Color("3a62b0"), Color("e8344e")],
		"glow": Color("ffffff"), "glow_mix": true, "ring_alpha": 1.0, "ring_shape": "compass", "ring_size": 1.42, "ring_rock": 0.45,
		"ring_steady": 1.0},
	"aura_hologram": {"name": "Hologram", "rarity": "epic", "collection": "cyber_neon", "desc": "Each piece flickers inside a scanning hologram cage.",
		"swatch": [Color("aef9ff"), Color("2ef6ff"), Color("0a2a40")],
		"glow": Color("2ef6ff"), "ring_boost": 1.4,
		"column": {"radius": 0.47, "height": 1.0, "base": Color("2ef6ff", 0.9), "tip": Color("aef9ff", 0.6), "body": 0.06, "fade": 0.9,
			"stripes": 18.0, "stripe_width": 0.1, "rings": 5.0, "ring_width": 0.08, "rise": 0.5, "flicker": 0.35, "boost": 1.3},
		"shape": "square", "colors": [Color("aef9ff"), Color("2ef6ff"), Color("2ef6ff")], "additive": true, "amount": 4, "lifetime": 0.9,
		"size": 0.05, "rise": Vector2(0.3, 0.6), "radius": 0.44, "height": 0.1, "flicker": true},
	"aura_level_up": {"name": "Level Up!", "rarity": "rare", "collection": "arcade_8bit", "desc": "Rings of light rise up each piece, with pixel sparkles: ding!",
		"swatch": [Color("7cff4f"), Color("ffd23f"), Color("1fae6a")],
		"glow": Color("7cff4f"),
		"column": {"radius": 0.43, "top": 0.85, "height": 0.95, "base": Color("4fdc2a"), "tip": Color("ffc21f"), "body": 0.0, "fade": 0.6,
			"rings": 3.0, "ring_width": 0.1, "rise": 0.8, "additive": false},
		"shape": "square", "colors": [Color("ffffff"), Color("ffffff"), Color("ffffff")], "additive": true, "amount": 5, "lifetime": 1.0,
		"size": 0.06, "rise": Vector2(0.4, 0.7), "radius": 0.42, "height": 0.1,
		"palette": [Color("7cff4f"), Color("ffd23f"), Color("4fd6ff"), Color("ffffff")]},
	"aura_spotlight": {"name": "Spotlight", "rarity": "rare", "collection": "concert_stage", "desc": "A warm stage spotlight shines down on each piece.",
		"swatch": [Color("fff6e0"), Color("fff1c8"), Color("2a1f40")],
		"glow": Color("fff1a0"), "glow_mix": true, "ring_alpha": 0.8, "ring_shape": "dot", "ring_size": 1.35, "ring_steady": 0.8,
		"column": {"radius": 0.5, "top": 0.42, "height": 1.5, "base": Color("fff6d8", 0.5), "tip": Color("fffbe6", 0.0), "body": 0.35, "fade": 1.1,
			"rim": 0.3, "additive": false},
		"shape": "dot", "colors": [Color("ffffff", 0.0), Color("fff6e0", 0.8), Color("fff1c8", 0.0)], "additive": true, "amount": 5, "lifetime": 2.6,
		"size": 0.04, "rise": Vector2(0.02, 0.1), "emit": "point", "radius": 0.4, "height": 0.7, "dir": Vector3(0, -1, 0), "spread": 180.0},
	"aura_twister": {"name": "Twister", "rarity": "epic", "collection": "sky_weather", "desc": "A little whirlwind spins around each piece, whipping up leaves.",
		"swatch": [Color("e4ecf6"), Color("a9b8d0"), Color("6f88a8")],
		"glow": Color("a9b8d0"), "glow_mix": true,
		"column": {"radius": 0.3, "top": 2.1, "height": 1.15, "base": Color("ffffff", 0.95), "tip": Color("c8d4e8", 0.6), "body": 0.04, "fade": 1.0,
			"stripes": 5.0, "stripe_width": 0.26, "twist": 1.6, "spin": 1.8, "additive": false},
		"shape": "leaf", "colors": [Color("9be15d"), Color("7ab85a"), Color("c8a070")], "amount": 6, "lifetime": 1.2, "size": 0.1,
		"rise": Vector2(0.5, 0.8), "radius": 0.34, "height": 0.1, "spin": 500.0, "spread": 35.0},
	"aura_rain_cloud": {"name": "Rain Cloud", "rarity": "common", "collection": "sky_weather", "desc": "Every piece gets its own little rain cloud. Gloomy!",
		"swatch": [Color("ffffff"), Color("d8e4f6"), Color("6fa8e8")],
		"glow": Color("6fa8e8"), "glow_mix": true,
		"orbits": [{"sprite": "cloud", "count": 2, "radius": 0.1, "height": 1.0, "speed": 0.06, "bob": 0.03, "bob_rate": 1.2, "size": 0.36}],
		"shape": "drop", "colors": [Color("dff0ff"), Color("9fd0ff"), Color("6fa8e8")], "amount": 6, "lifetime": 0.45, "size": 0.07,
		"rise": Vector2(0.6, 0.9), "gravity": -3.0, "emit": "above", "radius": 0.18, "height": 0.9, "dir": Vector3(0, -1, 0), "spread": 4.0,
		"upright": true, "curve": [Vector2(0.0, 1.0), Vector2(1.0, 1.0)]},
	"aura_angel_halo": {"name": "Angel Halo", "rarity": "rare", "collection": "magical_sparkle", "desc": "A golden halo floats over every piece as feathers drift down.",
		"swatch": [Color("fff3b8"), Color("ffcf3f"), Color("ffffff")],
		"glow": Color("ffe58a"),
		"halo": {"ring_shape": "halo", "glow": Color("ffffff"), "glow_mix": true, "ring_alpha": 1.0, "size": 0.44, "height": 1.0, "ring_bob": 0.035,
			"ring_steady": 1.0},
		"shape": "feather", "colors": [Color("ffffff"), Color("ffffff"), Color("fff6e0")], "amount": 3, "lifetime": 2.4, "size": 0.12,
		"rise": Vector2(0.0, 0.05), "gravity": -0.14, "emit": "above", "radius": 0.4, "height": 0.95, "spin": 70.0},
	"aura_sleepy": {"name": "Sleepy Zzz", "rarity": "common", "collection": "toys_fun", "desc": "Zzz... your pieces doze off between moves.",
		"swatch": [Color("ffffff"), Color("d6c2ff"), Color("7f6ad6")],
		"glow": Color("b8a6ff"), "glow_mix": true,
		"shape": "zee", "colors": [Color("ffffff", 0.0), Color("ffffff"), Color("d6c2ff")], "amount": 3, "lifetime": 2.0, "size": 0.21,
		"rise": Vector2(0.16, 0.22), "emit": "point", "radius": 0.04, "height": 0.78, "dir": Vector3(0.6, 1.0, 0.0), "spread": 8.0,
		"upright": true, "curve": [Vector2(0.0, 0.4), Vector2(0.8, 1.2), Vector2(1.0, 1.0)]},
	"aura_mystery": {"name": "Who Am I?", "rarity": "common", "collection": "classics", "desc": "Question marks circle every piece. Keep them guessing!",
		"swatch": [Color("ffd23f"), Color("ff8ec0"), Color("7fd6ff")],
		"glow": Color("c9a0ff"),
		"orbits": [{"sprite": "question", "count": 3, "radius": 0.36, "height": 0.95, "speed": 0.14, "bob": 0.05, "rock": 0.3, "size": 0.17,
			"colors": [Color("ffd23f"), Color("ff8ec0"), Color("7fd6ff")]}]},
	"aura_radar_sweep": {"name": "Radar Sweep", "rarity": "rare", "collection": "military_classic", "desc": "A radar screen sweeps beneath each piece and pings the area.",
		"swatch": [Color("c8ffd8"), Color("5aff8a"), Color("0f3a1c")],
		"glow": Color("1f9a46"), "glow_mix": true, "ring_alpha": 0.9, "ring_shape": "radar", "ring_size": 1.5, "ring_spin": -1.6, "ring_steady": 0.6,
		"shape": "ring", "emit": "flat", "colors": [Color("2fbf5a", 0.9), Color("1f9a46", 0.6), Color("1f9a46")], "amount": 2,
		"lifetime": 1.6, "size": 1.35, "height": 0.02},
	"aura_bat_swarm": {"name": "Bat Swarm", "rarity": "rare", "season": "halloween", "desc": "A flap of little bats circles your pieces.",
		"swatch": [Color("3a2550"), Color("8b5cf6"), Color("ff7a12")],
		"glow": Color("ff7a12"),
		"orbits": [{"sprite": "bat", "count": 4, "spacing": 1.3, "radius": 0.46, "height": 0.78, "speed": 0.42, "align": true, "bob": 0.08,
			"bob_rate": 3.5, "flap": 0.55, "wander": 0.15, "size": 0.2, "colors": [Color("3a2550"), Color("2b1740")]}],
		"shape": "dot", "colors": [Color("ffd27a"), Color("ff9a2e"), Color("ff5a1f")], "additive": true, "amount": 3, "lifetime": 1.2,
		"size": 0.05, "rise": Vector2(0.1, 0.25), "radius": 0.42, "height": 0.1, "flicker": true},
	"aura_snow_globe": {"name": "Snow Globe", "rarity": "epic", "collection": "ice_snow", "desc": "Each piece stands in its own snow globe, with snow swirling inside.",
		"swatch": [Color("ffffff"), Color("c8f2ff"), Color("8a5a3a")],
		"glow": Color("8a5a3a"), "glow_mix": true, "ring_shape": "ring", "ring_size": 1.25, "ring_alpha": 1.0, "ring_steady": 1.0,
		"column": {"shape": "dome", "radius": 0.56, "height": 1.08, "base": Color("dff6ff", 0.06), "tip": Color("ffffff", 0.06), "body": 1.0,
			"fade": 0.0, "rim": 0.6, "additive": false},
		"shape": "snowflake", "colors": [Color("ffffff"), Color("ffffff"), Color("dff6ff")], "amount": 8, "lifetime": 2.6, "size": 0.08,
		"rise": Vector2(0.05, 0.2), "gravity": -0.12, "emit": "point", "radius": 0.36, "height": 0.55, "spread": 180.0, "spin": 120.0},
	"aura_lantern_parade": {"name": "Lantern Parade", "rarity": "epic", "season": "lunar_new_year", "desc": "Red paper lanterns drift round every piece for good luck.",
		"swatch": [Color("e8283c"), Color("ffcf3f"), Color("7a0f0f")],
		"glow": Color("ff4a3a"),
		"orbits": [{"sprite": "lantern", "count": 3, "radius": 0.5, "height": 0.78, "speed": 0.1, "bob": 0.05, "bob_rate": 1.4, "rock": 0.25, "size": 0.21}],
		"shape": "sparkle", "colors": [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")], "additive": true, "amount": 4, "lifetime": 1.3,
		"size": 0.1, "rise": Vector2(0.1, 0.3), "radius": 0.45, "height": 0.2},
	"aura_lucky_dice": {"name": "Lucky Dice", "rarity": "rare", "collection": "toys_fun", "desc": "A pair of dice tumbles around your pieces. Feeling lucky?",
		"swatch": [Color("ffffff"), Color("e8344e"), Color("1d1736")],
		"glow": Color("ff8a3a"),
		"orbits": [{"sprite": "die", "count": 2, "radius": 0.5, "height": 0.5, "speed": 0.28, "spin": 4.5, "bob": 0.14, "bob_rate": 3.0, "size": 0.17}]},
	"aura_royal_crown": {"name": "Royal Crown", "rarity": "legendary", "collection": "royal_gold", "desc": "A golden crown floats over every piece on a turning sunburst.",
		"swatch": [Color("ffe680"), Color("ffcf3f"), Color("e8344e")],
		"glow": Color("ffcf3f"), "ring_shape": "rays", "ring_size": 1.5, "ring_spin": 0.35, "ring_boost": 1.3,
		"orbits": [{"sprite": "crown", "count": 1, "radius": 0.0, "height": 1.04, "speed": 0.0, "bob": 0.04, "bob_rate": 1.8, "rock": 0.12, "size": 0.32}],
		"shape": "sparkle", "colors": [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")], "additive": true, "amount": 6, "lifetime": 1.2,
		"size": 0.12, "rise": Vector2(0.1, 0.3), "radius": 0.4, "height": 0.2},
	"aura_hero_burst": {"name": "Hero Burst", "rarity": "rare", "collection": "comic_hero", "desc": "A comic-book burst throbs behind every piece. KA-POW!",
		"swatch": [Color("fff3b8"), Color("ffd23f"), Color("ff5a3a")],
		"glow": Color("ffffff"), "glow_mix": true, "ring_alpha": 1.0, "ring_shape": "burst", "ring_size": 1.45, "ring_throb": 0.05,
		"ring_steady": 1.0, "ring_rock": 0.12,
		"shape": "star", "colors": [Color("ffffff"), Color("ffe14d"), Color("ff9f1c")], "amount": 3, "lifetime": 0.8, "size": 0.14,
		"rise": Vector2(0.3, 0.5), "radius": 0.5, "height": 0.2, "spin": 180.0},
	"aura_bakunawa": {"name": "Bakunawa", "rarity": "legendary", "collection": "philippine_myths", "desc": "The moon-eating sea serpent of legend coils up around every piece.",
		"swatch": [Color("3fc5c0"), Color("ffe680"), Color("1a3a6a")],
		"glow": Color("3fc5c0"), "ring_boost": 1.2,
		"orbits": [
			{"sprite": "orb", "count": 22, "spacing": 0.17, "radius": 0.5, "height": 0.12, "climb": 0.55, "speed": 0.2, "bob": 0.03, "bob_rate": 3.0,
				"taper": 0.6, "size": 0.19, "colors": [Color("3fc5c0"), Color("2a9ab0"), Color("3fc5c0"), Color("ffe680")]},
			{"sprite": "serpent_head", "count": 1, "phase": 0.32, "radius": 0.5, "height": 0.12, "speed": 0.2, "bob": 0.03, "bob_rate": 3.0,
				"align": true, "size": 0.32, "colors": [Color("6fe0d8")]},
		],
		"shape": "sparkle", "colors": [Color("ffffff"), Color("c8fff8"), Color("3fc5c0")], "additive": true, "amount": 4, "lifetime": 1.4,
		"size": 0.1, "rise": Vector2(0.05, 0.2), "radius": 0.5, "height": 0.4, "flicker": true},
	"aura_soap_bubble": {"name": "Soap Bubble", "rarity": "rare", "collection": "cute_candy", "desc": "A wobbly rainbow soap bubble wraps every piece.",
		"swatch": [Color("ffffff"), Color("ff9ec7"), Color("7fd6ff")],
		"glow": Color("c8e8ff"),
		"column": {"shape": "dome", "radius": 0.56, "height": 1.02, "base": Color("ffffff", 0.06), "tip": Color("ffffff", 0.06), "body": 1.0,
			"fade": 0.0, "rim": 0.6, "rainbow": 1.0, "wobble": 0.04},
		"shape": "bubble", "colors": [Color("ffffff"), Color("e6faff"), Color("ffd6ea")], "amount": 3, "lifetime": 1.8, "size": 0.09,
		"rise": Vector2(0.2, 0.35), "radius": 0.5, "height": 0.2},
}

static var _ring_materials: Dictionary = {}
static var _ring_meshes: Dictionary = {}
static var _shaders: Dictionary = {}     # "ring/add" etc. -> Shader, shared by every style
static var _materials: Dictionary = {}   # "style/part" -> ShaderMaterial
static var _meshes: Dictionary = {}      # "style/orbit0", "cylinder", "dome" -> Mesh


## A ready-to-attach aura node for `style`, or null for "none"/unknown styles.
static func create(style: String) -> Node3D:
	if style == NONE or not STYLES.has(style):
		return null
	var s: Dictionary = STYLES[style]
	var root := Node3D.new()
	root.name = "Aura"

	var ring := MeshInstance3D.new()
	ring.mesh = _ring(s.get("ring_size", 1.3))
	ring.material_override = _ring_material(style, false)
	ring.position.y = 0.012
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	if s.get("scan", 0.0) > 0.0:
		# A second ring that the shader sweeps up and down the piece (neon scanner).
		var scan := MeshInstance3D.new()
		scan.mesh = _ring(s.get("ring_size", 1.3))
		scan.material_override = _ring_material(style, true)
		scan.position.y = 0.05
		scan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(scan)
	if s.has("halo"):
		# A flat ring floating over the piece (a halo), drawn by the ring shader.
		var h: Dictionary = s["halo"]
		var halo := MeshInstance3D.new()
		halo.mesh = _ring(h.get("size", 0.45))
		halo.material_override = _ring_material(style, false, "halo")
		halo.position.y = h.get("height", 1.05)
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(halo)
	if s.has("column"):
		var column := MeshInstance3D.new()
		column.mesh = _column_mesh(str(s["column"].get("shape", "cylinder")))
		column.material_override = _column_material(style)
		column.position.y = 0.02
		column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(column)
	var orbits: Array = s.get("orbits", [])
	for i in orbits.size():
		var orbit := MeshInstance3D.new()
		orbit.mesh = _orbit_mesh(style, i)
		orbit.material_override = _orbit_material(style, i)
		orbit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(orbit)
	if s.has("shape"):
		root.add_child(_emitter(s))
	for extra: Dictionary in s.get("particles", []):
		root.add_child(_emitter(extra))
	return root


## How high over the board `style` reaches, for framing pictures and previews: about 0.8 for
## auras that hug the piece, more for ones with something floating over it (a halo, a cloud).
static func reach(style: String) -> float:
	var s: Dictionary = STYLES.get(style, {})
	var top := 0.8
	for o: Dictionary in s.get("orbits", []):
		top = maxf(top, float(o.get("height", 0.45)) + float(o.get("climb", 0.0)) + float(o.get("bob", 0.0))
			+ float(o.get("size", 0.2)) * 0.5 + float(o.get("radius", 0.5)) * absf(sin(float(o.get("tilt", 0.0)))))
	if s.has("halo"):
		top = maxf(top, float(s["halo"].get("height", 1.05)) + 0.1)
	if s.has("column"):
		top = maxf(top, float(s["column"].get("height", 1.0)))
	if str(s.get("emit", "ring")) in ["above", "point"]:
		top = maxf(top, float(s.get("height", 0.1)) + 0.15)
	return top


## Particles around the piece. "emit" picks where they start: "ring" (default, around the stand),
## "above" (a disc over the piece, e.g. rain), "point" (a small ball at `height`) or "flat"
## (sprites lying on the board that grow and fade, e.g. ripples).
static func _emitter(s: Dictionary) -> CPUParticles3D:
	var shape: String = s["shape"]
	var emit: String = s.get("emit", "ring")
	var additive: bool = s.get("additive", false)
	var p: CPUParticles3D
	if emit == "flat":
		p = FxSprites.flat_particles(shape, additive, s.get("amount", 3), s.get("lifetime", 1.5), s.get("size", 1.0))
	else:
		p = FxSprites.particles(shape, additive, s.get("amount", 6), s.get("lifetime", 1.0), s.get("size", 0.15))
	p.local_coords = true
	p.preprocess = s.get("lifetime", 1.0)
	p.position.y = s.get("height", 0.1)
	var radius: float = s.get("radius", 0.42)
	match emit:
		"above":
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			p.emission_ring_axis = Vector3.UP
			p.emission_ring_radius = radius
			p.emission_ring_inner_radius = 0.0
			p.emission_ring_height = 0.05
		"point":
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = radius
		"flat":
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINT
		_:
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			p.emission_ring_axis = Vector3.UP
			p.emission_ring_radius = radius
			p.emission_ring_inner_radius = radius * 0.7
			p.emission_ring_height = 0.15
	p.direction = s.get("dir", Vector3.UP)
	p.spread = s.get("spread", 20.0)
	var rise: Vector2 = s.get("rise", Vector2(0.2, 0.4))
	p.initial_velocity_min = rise.x
	p.initial_velocity_max = rise.y
	p.gravity = Vector3(0.0, s.get("gravity", 0.0), 0.0)
	if emit != "flat":
		if s.get("upright", false):
			p.angle_min = -12.0
			p.angle_max = 12.0
		else:
			FxTextures.random_angle(p, shape)
	var spin: float = s.get("spin", 0.0)
	p.angular_velocity_min = -spin
	p.angular_velocity_max = spin
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	if emit == "flat":
		p.scale_amount_min = 0.9
		p.scale_amount_max = 1.0
		p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.15), Vector2(1.0, 1.0)])
	elif s.has("curve"):
		p.scale_amount_curve = FxTextures.curve(s["curve"])
	else:
		p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.3), Vector2(0.2, 1.0), Vector2(0.8, 0.9), Vector2(1.0, 0.0)])
	p.color_ramp = FxTextures.gradient(s["colors"])
	if s.get("rainbow", false):
		p.color_initial_ramp = FxTextures.rainbow()
	if s.has("palette"):
		var palette := Gradient.new()
		palette.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		var offsets := PackedFloat32Array()
		for i in (s["palette"] as Array).size():
			offsets.append(float(i) / (s["palette"] as Array).size())
		palette.offsets = offsets
		palette.colors = PackedColorArray(s["palette"])
		p.color_initial_ramp = palette
	if s.get("flicker", false):
		p.explosiveness = 0.0
		p.randomness = 1.0
		p.emission_ring_height = 0.6
		p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 1.0), Vector2(0.5, 1.1), Vector2(1.0, 0.6)])
	return p


static func _ring(size := 1.3) -> PlaneMesh:
	if not _ring_meshes.has(size):
		var m := PlaneMesh.new()
		m.size = Vector2(size, size)
		_ring_meshes[size] = m
	return _ring_meshes[size]


## One shared shader per blend mode for every ring, halo and ground pattern.
static func _ring_shader(mix: bool) -> Shader:
	var key := "ring/%s" % mix
	if not _shaders.has(key):
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode unshaded, %s, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D ring_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float rainbow = 0.0;
uniform float boost = 1.0;
uniform float scan = 0.0;
uniform float spin = 0.0;
uniform float rock = 0.0;
uniform float bob = 0.0;
uniform float throb = 0.0;
uniform float steady = 0.0;
varying float phase;
varying float sweep;
vec3 hue(float h) { return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0); }
void vertex() {
	phase = MODEL_MATRIX[3].x * 1.7 + MODEL_MATRIX[3].z * 2.3;
	sweep = 0.5 + 0.5 * sin(TIME * 1.8 + phase);
	VERTEX.y += sweep * scan + bob * sin(TIME * 2.2 + phase);
	VERTEX.xz *= (1.0 - 0.3 * sweep * step(0.001, scan)) * (1.0 + throb * sin(TIME * 7.0 + phase));
	if (spin != 0.0 || rock != 0.0) {
		float a = TIME * spin + rock * sin(TIME * 1.3 + phase) + phase;
		UV = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * (UV - 0.5) + 0.5;
	}
}
void fragment() {
	vec4 t = texture(ring_tex, UV);
	float pulse = mix(0.72 + 0.28 * sin(TIME * 2.6 + phase), 1.0, steady);
	float ang = atan(UV.y - 0.5, UV.x - 0.5) / 6.2832;
	vec3 c = mix(tint.rgb, hue(fract(TIME * 0.3 + ang + phase * 0.05)), rainbow);
	ALBEDO = t.rgb * c * boost;
	ALPHA = t.a * tint.a * pulse * (scan > 0.0 ? 1.0 - 0.5 * sweep : 1.0);
	if (spin != 0.0 || rock != 0.0) {
		ALPHA *= step(length(UV - 0.5), 0.5);
	}
}
""" % ("blend_mix" if mix else "blend_add")
		_shaders[key] = shader
	return _shaders[key]


## One material per style (and part), shared by every piece. The pulse phase comes from the
## piece's world position so neighbouring rings don't throb in lockstep. `part` "halo" reads the
## style's "halo" settings instead of its ground ring.
static func _ring_material(style: String, scanning: bool, part := "ring") -> ShaderMaterial:
	var key := "%s/%s/%s" % [style, scanning, part]
	if _ring_materials.has(key):
		return _ring_materials[key]
	var s: Dictionary = STYLES[style]
	if part == "halo":
		s = s["halo"]
	var mix: bool = s.get("glow_mix", false)
	var m := ShaderMaterial.new()
	m.shader = _ring_shader(mix)
	m.set_shader_parameter("tint", Color(s.get("glow", Color.WHITE), s.get("ring_alpha", 0.8 if mix else 0.95)))
	m.set_shader_parameter("ring_tex", FxSprites.texture(s.get("ring_shape", "glow_ring")))
	m.set_shader_parameter("rainbow", s.get("rainbow_ring", 0.0))
	m.set_shader_parameter("boost", s.get("ring_boost", 1.0))
	m.set_shader_parameter("scan", s.get("scan", 0.0) if scanning else 0.0)
	m.set_shader_parameter("spin", s.get("ring_spin", 0.0))
	m.set_shader_parameter("rock", s.get("ring_rock", 0.0))
	m.set_shader_parameter("bob", s.get("ring_bob", 0.0))
	m.set_shader_parameter("throb", s.get("ring_throb", 0.0))
	m.set_shader_parameter("steady", s.get("ring_steady", 0.0))
	m.render_priority = 1
	_ring_materials[key] = m
	return m


# --- Orbiters ------------------------------------------------------------------------------------
# Sprites circling the piece, all in one mesh: each quad carries its orbit phase, lane and orbit
# yaw, and the shader moves and billboards it, so a whole swarm is one draw call and no script.
# Orbit keys: sprite, count, groups (orbits sharing the count), spacing (phase gap along a group),
# group_phase, yaws (orbit plane turn per group), phase, radius, height, speed (turns/s), tilt
# (orbit plane tilt, radians), bob, bob_rate, spin (sprite turn, rad/s), rock, align (face the way
# it flies), flat (lie on the board), flap (wing beat), wander, climb (height gained along a
# group), taper (size lost along a group), size, colors (per sprite), twinkle, additive, boost.

static func _orbit_mesh(style: String, index: int) -> ArrayMesh:
	var key := "%s/orbit%d" % [style, index]
	if _meshes.has(key):
		return _meshes[key]
	var o: Dictionary = STYLES[style]["orbits"][index]
	var count: int = o.get("count", 3)
	var groups: int = maxi(1, o.get("groups", 1))
	var per := ceili(count / float(groups))
	var spacing: float = o.get("spacing", TAU / per)
	var yaws: Array = o.get("yaws", [0.0])
	var colors: Array = o.get("colors", [Color.WHITE])
	var size: float = o.get("size", 0.2)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]
	var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for i in count:
		var g := i % groups
		var k := i / groups
		var phase: float = o.get("phase", 0.0) - k * spacing + g * float(o.get("group_phase", 0.0))
		var lane := k / maxf(1.0, per - 1.0)
		var sz := size * (1.0 - float(o.get("taper", 0.0)) * lane)
		var col: Color = colors[i % colors.size()]
		for v in [0, 1, 2, 0, 2, 3]:
			st.set_color(col)
			st.set_uv(uvs[v])
			st.set_uv2(Vector2(phase, lane))
			st.add_vertex(Vector3(corners[v].x * sz, corners[v].y * sz, float(yaws[g % yaws.size()])))
	var mesh := st.commit()
	mesh.custom_aabb = AABB(Vector3(-1.4, -0.3, -1.4), Vector3(2.8, 2.4, 2.8))
	_meshes[key] = mesh
	return mesh


static func _orbit_shader(additive: bool) -> Shader:
	var key := "orbit/%s" % additive
	if not _shaders.has(key):
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode unshaded, %s, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
uniform sampler2D sprite : source_color, filter_linear_mipmap;
uniform float radius = 0.5;
uniform float height = 0.45;
uniform float speed = 0.25;
uniform float tilt = 0.0;
uniform float bob = 0.0;
uniform float bob_rate = 2.0;
uniform float spin = 0.0;
uniform float rock = 0.0;
uniform float align = 0.0;
uniform float lie_flat = 0.0;
uniform float flap = 0.0;
uniform float wander = 0.0;
uniform float climb = 0.0;
uniform float twinkle = 0.0;
uniform float boost = 1.0;
varying vec4 tint;
varying float glint;

vec3 orbit_at(float a, float yaw, float lane, float seed) {
	float r = radius * (1.0 + wander * sin(TIME * 1.7 + a * 3.0 + seed));
	vec3 c = vec3(cos(a) * r, 0.0, sin(a) * r);
	c = vec3(c.x, -c.z * sin(tilt), c.z * cos(tilt));
	c = vec3(c.x * cos(yaw) - c.z * sin(yaw), c.y, c.x * sin(yaw) + c.z * cos(yaw));
	c.y += height + lane * climb;
	return c;
}

void vertex() {
	float seed = MODEL_MATRIX[3].x * 1.7 + MODEL_MATRIX[3].z * 2.3;
	float a = UV2.x + (TIME + seed) * speed * 6.2832;
	float yaw = VERTEX.z;
	vec3 c = orbit_at(a, yaw, UV2.y, seed);
	c.y += bob * sin(TIME * bob_rate + UV2.x * 2.0 + seed);
	vec2 corner = VERTEX.xy;
	corner.y *= 1.0 - flap * (0.5 + 0.5 * sin(TIME * 16.0 + UV2.x * 5.0));
	float scale = length(MODEL_MATRIX[0].xyz);
	float step_a = 0.05 * (speed < 0.0 ? -1.0 : 1.0);
	if (lie_flat > 0.5) {
		vec3 t = normalize(orbit_at(a + step_a, yaw, UV2.y, seed) - orbit_at(a, yaw, UV2.y, seed));
		vec3 b = normalize(cross(vec3(0.0, 1.0, 0.0), t));
		vec3 p = c + (t * corner.x + b * corner.y) * scale;
		VERTEX = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	} else {
		vec3 view_c = (MODELVIEW_MATRIX * vec4(c, 1.0)).xyz;
		float ang = spin != 0.0 ? TIME * spin + UV2.x : 0.0;
		ang += rock * sin(TIME * 1.5 + UV2.x + seed);
		if (align > 0.5) {
			vec3 ahead = (MODELVIEW_MATRIX * vec4(orbit_at(a + step_a, yaw, UV2.y, seed), 1.0)).xyz;
			vec2 d = ahead.xy - view_c.xy;
			if (d.x < 0.0) {
				corner.y = -corner.y;
			}
			ang = atan(d.y, d.x);
		}
		corner = vec2(corner.x * cos(ang) - corner.y * sin(ang), corner.x * sin(ang) + corner.y * cos(ang));
		VERTEX = view_c + vec3(corner * scale, 0.0);
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
	tint = COLOR;
	glint = 1.0 - twinkle * (0.5 + 0.5 * sin(TIME * 6.0 + UV2.x * 13.0 + seed));
}

void fragment() {
	vec4 t = texture(sprite, UV);
	ALBEDO = t.rgb * tint.rgb * boost;
	ALPHA = t.a * tint.a * glint;
}
""" % ("blend_add" if additive else "blend_mix")
		_shaders[key] = shader
	return _shaders[key]


static func _orbit_material(style: String, index: int) -> ShaderMaterial:
	var key := "%s/orbit%d" % [style, index]
	if _materials.has(key):
		return _materials[key]
	var o: Dictionary = STYLES[style]["orbits"][index]
	var m := ShaderMaterial.new()
	m.shader = _orbit_shader(o.get("additive", false))
	m.set_shader_parameter("sprite", FxSprites.texture(o.get("sprite", "dot")))
	for param: String in ["radius", "height", "speed", "tilt", "bob", "bob_rate", "spin", "rock", "align", "flat", "flap",
			"wander", "climb", "twinkle", "boost"]:
		if o.has(param):
			var value: Variant = o[param]
			m.set_shader_parameter("lie_flat" if param == "flat" else param, (1.0 if value else 0.0) if value is bool else float(value))
	m.render_priority = 2
	_materials[key] = m
	return m


# --- Columns -------------------------------------------------------------------------------------
# A see-through cylinder, cone or dome around the piece, patterned by one shared shader: bars
# around it (stripes, twist, spin), bands rising up it (rings, rise), a glassy rim, a rainbow.
# Column keys: shape ("cylinder"/"dome"), radius, top (top radius, x radius), height, base / tip
# colours, body (fill), fade (towards the top), stripes, stripe_width, twist, spin, rings,
# ring_width, rise, rim, rainbow, flicker, wobble, boost, additive.

static func _column_mesh(shape: String) -> ArrayMesh:
	if _meshes.has(shape):
		return _meshes[shape]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 32
	var rows := 10 if shape == "dome" else 1
	var at := func(i: int, j: int) -> Array:
		var t := TAU * i / segments
		var v := float(j) / rows
		var ring := cos(v * PI * 0.5) if shape == "dome" else 1.0
		var y := sin(v * PI * 0.5) if shape == "dome" else v
		var pos := Vector3(cos(t) * ring, y, sin(t) * ring)
		var normal := pos.normalized() if shape == "dome" else Vector3(cos(t), 0.0, sin(t))
		return [pos, normal, Vector2(float(i) / segments, v)]
	for j in rows:
		for i in segments:
			var quad := [at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1)]
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_normal(quad[k][1])
				st.set_uv(quad[k][2])
				st.add_vertex(quad[k][0])
	var mesh := st.commit()
	mesh.custom_aabb = AABB(Vector3(-2.0, -0.1, -2.0), Vector3(4.0, 2.8, 4.0))
	_meshes[shape] = mesh
	return mesh


static func _column_shader(additive: bool) -> Shader:
	var key := "column/%s" % additive
	if not _shaders.has(key):
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode unshaded, %s, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 base_color : source_color = vec4(1.0);
uniform vec4 tip_color : source_color = vec4(1.0);
uniform float radius = 0.45;
uniform float top = 1.0;
uniform float height = 1.0;
uniform float body = 0.3;
uniform float fade = 1.5;
uniform float stripes = 0.0;
uniform float stripe_width = 0.3;
uniform float twist = 0.0;
uniform float spin = 0.0;
uniform float rings = 0.0;
uniform float ring_width = 0.12;
uniform float rise = 0.0;
uniform float rim = 0.0;
uniform float rainbow = 0.0;
uniform float flicker = 0.0;
uniform float wobble = 0.0;
uniform float boost = 1.0;
varying float phase;
vec3 hue(float h) { return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0); }
float band(float x, float w) { return 1.0 - smoothstep(w * 0.5 - 0.03, w * 0.5 + 0.03, abs(fract(x) - 0.5)); }
void vertex() {
	phase = MODEL_MATRIX[3].x * 1.7 + MODEL_MATRIX[3].z * 2.3;
	float v = UV.y;
	VERTEX.xz *= radius * mix(1.0, top, v) * (1.0 + wobble * sin(TIME * 3.0 + VERTEX.y * 5.0 + atan(VERTEX.z, VERTEX.x) * 2.0 + phase));
	VERTEX.y *= height;
}
void fragment() {
	float u = UV.x;
	float v = UV.y;
	float a = pow(clamp(1.0 - v, 0.0, 1.0), fade);
	float pattern = body;
	if (stripes > 0.0) {
		pattern += band(u * stripes + v * twist - TIME * spin, stripe_width);
	}
	if (rings > 0.0) {
		pattern += band(v * rings - TIME * rise + phase * 0.1, ring_width) * 1.2;
	}
	float fres = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.5) * rim;
	float blink = 1.0 - flicker * step(0.75, fract(sin(floor(TIME * 14.0) + phase) * 43758.5));
	vec4 c = mix(base_color, tip_color, v);
	vec3 col = mix(c.rgb, hue(fract(u * 2.0 + v * 0.5 + TIME * 0.2)), rainbow);
	ALBEDO = col * boost + vec3(fres * 0.6);
	ALPHA = clamp((a * pattern * c.a + fres) * blink, 0.0, 1.0);
}
""" % ("blend_add" if additive else "blend_mix")
		_shaders[key] = shader
	return _shaders[key]


static func _column_material(style: String) -> ShaderMaterial:
	var key := "%s/column" % style
	if _materials.has(key):
		return _materials[key]
	var c: Dictionary = STYLES[style]["column"]
	var m := ShaderMaterial.new()
	m.shader = _column_shader(c.get("additive", true))
	m.set_shader_parameter("base_color", c.get("base", Color.WHITE))
	m.set_shader_parameter("tip_color", c.get("tip", Color(1, 1, 1, 0)))
	for param: String in ["radius", "top", "height", "body", "fade", "stripes", "stripe_width", "twist", "spin", "rings",
			"ring_width", "rise", "rim", "rainbow", "flicker", "wobble", "boost"]:
		if c.has(param):
			m.set_shader_parameter(param, float(c[param]))
	m.render_priority = 1
	_materials[key] = m
	return m
