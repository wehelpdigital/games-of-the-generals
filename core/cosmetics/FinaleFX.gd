class_name FinaleFX
extends Node3D
## Victory finales: a short celebration on the winner's half when a match ends (about 2.6 s), the
## winner's equipped finale, seen by both players. The winner's pieces dance and the half fills
## with confetti, fireworks, balloons... A tap anywhere skips it (`skip()`), and `finished` fires
## either way, so the game-over card waits for it at most DURATION. It only moves pieces in place
## and puts the board back as it was; reduced effects (AmbienceFX.reduced) use fewer particles.
##
##     var fx := FinaleFX.play(board, Ranks.WHITE, "finale_fireworks")
##     await fx.finished

signal finished

const DEFAULT := "finale_jump"
const DURATION := 2.6

const STYLES := {
	"finale_jump": {"name": "Victory Hop", "rarity": "common", "collection": "classics", "act": "jump",
		"desc": "Your army jumps for joy in a happy wave.",
		"swatch": [Color("ffe58a"), Color("ffcf3f"), Color("ff8a1f")]},
	"finale_confetti": {"name": "Confetti Cannons", "rarity": "common", "collection": "toys_fun", "act": "confetti",
		"desc": "Two cannons blast confetti over your half. Pop!",
		"swatch": [Color("ff4f8b"), Color("ffd23f"), Color("3d8bff")]},
	"finale_balloons": {"name": "Balloon Release", "rarity": "common", "collection": "cute_candy", "act": "balloons",
		"desc": "A bunch of bright balloons floats up from your pieces.",
		"swatch": [Color("ff5a5f"), Color("ffd23f"), Color("27c98f")]},
	"finale_fireworks": {"name": "Fireworks", "rarity": "rare", "collection": "sky_weather", "act": "fireworks",
		"desc": "Rockets whistle up behind your army and burst in colour.",
		"swatch": [Color("1b1440"), Color("ff4f8b"), Color("ffd23f")]},
	"finale_conga": {"name": "Conga Line", "rarity": "rare", "collection": "concert_stage", "act": "conga",
		"desc": "Hips left, hips right! Your pieces dance to the beat.",
		"swatch": [Color("ff2bd6"), Color("b84dff"), Color("3ad6ff")]},
	"finale_wave": {"name": "Stadium Wave", "rarity": "rare", "collection": "concert_stage", "act": "wave",
		"desc": "A roaring wave rolls across your army, twice.",
		"swatch": [Color("3d8bff"), Color("ffffff"), Color("ff5a5f")], "pair": {"arena": "concert_arena", "board": "board_stage_lights"}},
	"finale_parade": {"name": "Victory Parade", "rarity": "rare", "collection": "military_classic", "act": "parade",
		"desc": "Your army marches in place under falling streamers.",
		"swatch": [Color("6f8f4e"), Color("ffd23f"), Color("e8344e")]},
	"finale_fizz": {"name": "Sparkle Fizz", "rarity": "rare", "collection": "royal_gold", "act": "fizz",
		"desc": "Golden sparkle fountains bubble up from every piece.",
		"swatch": [Color("fff6c8"), Color("ffd24a"), Color("e0a520")], "pair": {"arena": "deep_space", "board": "board_midnight_gold"}},
	"finale_trophy": {"name": "Trophy Rise", "rarity": "epic", "collection": "royal_gold", "act": "trophy",
		"desc": "A giant gold trophy rises from your half in a shower of glitter.",
		"swatch": [Color("ffd54a"), Color("e0a520"), Color("4a2a1a")]},
	"finale_rainbow": {"name": "Rainbow Arc", "rarity": "epic", "collection": "magical_sparkle", "act": "rainbow",
		"desc": "A sparkling rainbow arches over your victorious army.",
		"swatch": [Color("ff4d6d"), Color("ffd23f"), Color("4dffb0"), Color("6f8bff")]},
	"finale_supernova": {"name": "Supernova", "rarity": "legendary", "collection": "space_opera", "act": "supernova",
		"desc": "Your army floats up as a starburst explodes over the board.",
		"swatch": [Color("1b1440"), Color("ffd24a"), Color("a58bff")]},
	"finale_dragon_dance": {"name": "Dragon Dance", "rarity": "epic", "season": "lunar_new_year", "act": "dragon",
		"desc": "A red and gold dance dragon weaves over your half, firecrackers popping.",
		"swatch": [Color("d62828"), Color("ffcf3f"), Color("8a1c1c")]},
	"finale_gift_pop": {"name": "Gift Pop", "rarity": "rare", "season": "christmas", "act": "gifts",
		"desc": "Presents pop out of your pieces in a flurry of snow.",
		"swatch": [Color("e63946"), Color("ffffff"), Color("2f8f4e")], "pair": {"arena": "moonlit_rooftops", "board": "board_moonlit_roof"}},
	"finale_ghost_parade": {"name": "Ghost Parade", "rarity": "rare", "season": "halloween", "act": "ghosts",
		"desc": "Friendly ghosts and bats swirl up from your army.",
		"swatch": [Color("2b1740"), Color("ffffff"), Color("ff7a12")]},
	"finale_love_rain": {"name": "Love Rain", "rarity": "rare", "season": "valentines", "act": "hearts",
		"desc": "It rains hearts on your half while your pieces sway.",
		"swatch": [Color("ffd1e1"), Color("ff6f9f"), Color("ff3b6e")]},
	"finale_midnight": {"name": "Midnight Countdown", "rarity": "rare", "season": "new_year", "act": "gold_fireworks",
		"desc": "Gold and silver fireworks to ring in the win.",
		"swatch": [Color("1b1440"), Color("ffcf3f"), Color("ffffff")]},
	"finale_banderitas": {"name": "Banderitas", "rarity": "rare", "season": "fiesta", "act": "fiesta",
		"desc": "Fiesta time! Colourful buntings flutter down while your army dances.",
		"swatch": [Color("ff4f8b"), Color("ffd23f"), Color("27c98f"), Color("3d8bff")]},	# --- Wave 1 ---
	"finale_take_a_bow": {"name": "Take a Bow", "rarity": "common", "collection": "classics", "act": "bow",
		"desc": "Your army bows to the crowd in two graceful waves while roses rain down.",
		"swatch": [Color("ffd1dc"), Color("ff4f7b"), Color("c8102e")]},
	"finale_bubble_party": {"name": "Bubble Party", "rarity": "common", "collection": "cute_candy", "act": "bubbles",
		"desc": "Bubbles everywhere! They rise from your half and pop while your pieces bob along.",
		"swatch": [Color("e8f8ff"), Color("ffc2e0"), Color("b8f3ff")]},
	"finale_paper_planes": {"name": "Paper Planes", "rarity": "common", "collection": "sky_weather", "act": "planes",
		"desc": "Your pieces launch paper planes that loop and glide away over the board.",
		"swatch": [Color("ffffff"), Color("8fd8ff"), Color("ffe14d")]},
	"finale_hat_toss": {"name": "Hat Toss", "rarity": "common", "collection": "wild_west", "act": "hats",
		"desc": "Yee-haw! Cowboy hats fly into the air as a tumbleweed rolls on by.",
		"swatch": [Color("c0641e"), Color("8a5a2a"), Color("e8c98a")]},
	"finale_high_score": {"name": "High Score", "rarity": "rare", "collection": "arcade_8bit", "act": "highscore",
		"desc": "HIGH SCORE! Your pieces jump in chunky pixel steps as BONUS! tags pop up in a shower of pixel confetti.",
		"swatch": [Color("1fae6a"), Color("ffd23f"), Color("1d1736")]},
	"finale_laurel": {"name": "Laurel Crown", "rarity": "rare", "collection": "greek_gods", "act": "laurel",
		"desc": "A giant laurel wreath descends over your army as leaves drift down from on high.",
		"swatch": [Color("7ab04a"), Color("ffcf3f"), Color("f4f1ea")]},
	"finale_fireflies": {"name": "Firefly Lights", "rarity": "rare", "collection": "philippine_myths", "act": "fireflies",
		"desc": "Hundreds of fireflies rise from your half and blink around your swaying pieces.",
		"swatch": [Color("1d2a3a"), Color("e8ff7a"), Color("7ad6a0")]},
	"finale_comic_pow": {"name": "POW! WOW!", "rarity": "rare", "collection": "comic_hero", "act": "pow",
		"desc": "POW! BAM! WOW! Comic bursts pop up all over your half with every jump.",
		"swatch": [Color("ffe14d"), Color("e8344e"), Color("1d1736")]},
	"finale_zombie_shuffle": {"name": "Zombie Shuffle", "rarity": "rare", "collection": "zombie_outbreak", "act": "shuffle",
		"desc": "Your army does the zombie shuffle, lurching in time through a creeping green fog.",
		"swatch": [Color("9acd5a"), Color("6a9a2a"), Color("3a2f4a")]},
	"finale_garden": {"name": "Garden Bloom", "rarity": "rare", "collection": "nature_garden", "act": "garden",
		"desc": "Flowers spring up all around your army in a shower of petals.",
		"swatch": [Color("ff7ab0"), Color("ffd23f"), Color("3fa85a")]},
	"finale_medal": {"name": "Medal Ceremony", "rarity": "rare", "collection": "military_classic", "act": "medal",
		"desc": "A giant medal swings down on its ribbon and your army salutes.",
		"swatch": [Color("ffcf3f"), Color("e8344e"), Color("2f6bd8")]},
	"finale_full_moon": {"name": "Full Moon", "rarity": "rare", "collection": "spooky", "act": "moon",
		"desc": "A huge full moon rises over the board as bats flutter across it.",
		"swatch": [Color("fff6c8"), Color("5a3a9a"), Color("1d1030")]},
	"finale_banners": {"name": "Royal Banners", "rarity": "rare", "collection": "fantasy_kingdom", "act": "banners",
		"desc": "Heraldic banners rise up over the board and your army bows to the kingdom.",
		"swatch": [Color("6a4ad6"), Color("ffcf3f"), Color("e8344e")]},
	"finale_blossom_storm": {"name": "Blossom Storm", "rarity": "rare", "collection": "sakura_blossom", "act": "blossom",
		"desc": "A whirlwind of cherry petals spins round your army as it bows.",
		"swatch": [Color("ffe3ee"), Color("ff9ec7"), Color("ff6f9f")]},
	"finale_vanish": {"name": "Smoke and Shadows", "rarity": "rare", "collection": "ninja_clan", "act": "ninja",
		"desc": "Smoke bombs! Your pieces vanish one by one and reappear with a spin as shuriken fly past.",
		"swatch": [Color("f4f1ff"), Color("6e678c"), Color("1d1736")]},
	"finale_disco": {"name": "Disco Ball", "rarity": "epic", "collection": "synthwave", "act": "disco",
		"desc": "A mirror ball drops in and scatters colour while your army hits the dance floor.",
		"swatch": [Color("e8ecff"), Color("e83a9a"), Color("3ad6ff")]},
	"finale_tinikling": {"name": "Tinikling", "rarity": "epic", "collection": "pinoy_life", "act": "tinikling",
		"desc": "Clap, clap, tap! Bamboo poles clap in front of your army as it hops in time to the dance.",
		"swatch": [Color("e8c98a"), Color("5fbf5a"), Color("e8344e"), Color("ffd23f")]},
	"finale_kaiju_stomp": {"name": "Giant Footsteps", "rarity": "epic", "collection": "kaiju_attack", "act": "kaiju",
		"desc": "STOMP. STOMP. A giant foot shakes the board and your army bounces with every step.",
		"swatch": [Color("4a8a3a"), Color("fff6e0"), Color("e8541c")]},
	"finale_treasure": {"name": "Treasure Chest", "rarity": "epic", "collection": "treasure_seas", "act": "treasure",
		"desc": "A treasure chest rises in front of your army and bursts open in a fountain of gold.",
		"swatch": [Color("8a5a2a"), Color("ffcf3f"), Color("1f7fae")]},
	"finale_neon_sign": {"name": "Neon Victory", "rarity": "epic", "collection": "cyber_neon", "act": "neon",
		"desc": "A neon sign flickers on over the board: VICTORY! Your army bounces to the beat.",
		"swatch": [Color("1b1440"), Color("ff2bd6"), Color("3ad6ff")]},
	"finale_airship": {"name": "Airship Flyby", "rarity": "epic", "collection": "steampunk", "act": "airship",
		"desc": "A brass airship drifts over your army, scattering streamers and spinning cogs.",
		"swatch": [Color("c8a060"), Color("a8742a"), Color("6b3e22")]},
	"finale_aurora": {"name": "Northern Lights", "rarity": "epic", "collection": "ice_snow", "act": "aurora",
		"desc": "Curtains of green and violet light ripple over the board as snow falls.",
		"swatch": [Color("1b2a4a"), Color("4dffb0"), Color("b84dff")]},
	"finale_thunder": {"name": "Thunder Strike", "rarity": "epic", "collection": "norse_vikings", "act": "thunder",
		"desc": "Lightning strikes again and again around your army as runes drift in the air.",
		"swatch": [Color("1d2a4a"), Color("bfeaff"), Color("ffe14d")]},
	"finale_pyramid": {"name": "Golden Pyramid", "rarity": "epic", "collection": "ancient_egypt", "act": "pyramid",
		"desc": "A golden pyramid rises over the board in the sun's rays and your army bows before it.",
		"swatch": [Color("ffcf3f"), Color("e0a520"), Color("2a6ab0")]},
	"finale_breakdance": {"name": "Breakdance Battle", "rarity": "epic", "collection": "street_graffiti", "act": "breakdance",
		"desc": "Head spins and toprocks in clouds of spray paint. Your crew wins the battle.",
		"swatch": [Color("ee5a1a"), Color("3ad6ff"), Color("ffd23f")]},
	"finale_pinata": {"name": "Piñata Smash", "rarity": "epic", "collection": "toys_fun", "act": "pinata",
		"desc": "Whack, whack... SMASH! A star piñata bursts over your army in a rain of candy.",
		"swatch": [Color("ff5a5f"), Color("ffd23f"), Color("3d8bff"), Color("27c98f")]},
	"finale_volcano": {"name": "Volcano Eruption", "rarity": "epic", "collection": "lava_fire", "act": "volcano",
		"desc": "A volcano rises over the board and erupts, raining glowing lava and embers.",
		"swatch": [Color("3a2a2a"), Color("ff7a1a"), Color("ffe14d")]},
	"finale_power_aura": {"name": "Power Aura", "rarity": "epic", "collection": "anime_power", "act": "aura",
		"desc": "Your whole army powers up in blazing auras and a pillar of light splits the sky.",
		"swatch": [Color("fff6c8"), Color("ffd23f"), Color("e8402c")]},
	"finale_whale": {"name": "Whale Breach", "rarity": "legendary", "collection": "ocean_water", "act": "whale",
		"desc": "A giant whale breaches out of the board in a huge arc, spouting, and splashes back down.",
		"swatch": [Color("3d6bd6"), Color("dfe8ff"), Color("1fa0c8")]},
	"finale_coronation": {"name": "Coronation", "rarity": "legendary", "collection": "royal_gold", "act": "coronation",
		"desc": "A giant jewelled crown descends over your army in a shower of gold.",
		"swatch": [Color("ffd54a"), Color("e8344e"), Color("3d8bff"), Color("6a1a3a")]},
	"finale_snowman": {"name": "Snowman Build", "rarity": "epic", "season": "christmas", "act": "snowman",
		"desc": "Plop, plop, plop! A snowman builds itself in front of your army, hat, scarf and all.",
		"swatch": [Color("ffffff"), Color("e63946"), Color("1d1736")]},
	"finale_pumpkin_patch": {"name": "Pumpkin Patch", "rarity": "rare", "season": "halloween", "act": "pumpkins",
		"desc": "Glowing jack-o'-lanterns pop up all around your army. Boo!",
		"swatch": [Color("ff8a1f"), Color("ffcf3f"), Color("2b1740")]},
	"finale_red_envelopes": {"name": "Red Envelopes", "rarity": "rare", "season": "lunar_new_year", "act": "envelopes",
		"desc": "Lucky red envelopes flutter down over your army with a jingle of gold.",
		"swatch": [Color("d62828"), Color("ffcf3f"), Color("8a1c1c")]},
	"finale_sun_and_stars": {"name": "Sun and Stars", "rarity": "rare", "season": "kalayaan", "act": "sunstars",
		"desc": "A golden sun and three stars rise over the board in a storm of confetti.",
		"swatch": [Color("ffcf3f"), Color("0038a8"), Color("ce1126"), Color("ffffff")]},
	"finale_autumn_wind": {"name": "Autumn Wind", "rarity": "rare", "season": "thanksgiving", "act": "autumn",
		"desc": "A gust of autumn leaves sweeps across the board and your army jumps into the piles.",
		"swatch": [Color("ff8a1f"), Color("c8401c"), Color("ffcf3f")]},
	"finale_beach_balls": {"name": "Beach Balls", "rarity": "rare", "season": "summer", "act": "beach",
		"desc": "Beach balls bounce across your half under the summer sun.",
		"swatch": [Color("ffffff"), Color("ff5a5f"), Color("3d8bff"), Color("ffd23f")]},
	# World Cultures (WorldCultures).
	"finale_dragon_kite": {"name": "Dragon Kite", "rarity": "epic", "collection": "world_china", "act": "dragon_kite",
		"desc": "A long dragon kite of red-and-gold discs snakes across the sky over your army, its tail fluttering, as plum petals fall.",
		"swatch": [Color("d82a2a"), Color("f0c030"), Color("2a9a5a")]},
	"finale_lantern_glow": {"name": "Lantern Glow", "rarity": "epic", "collection": "world_vietnam", "act": "lantern_glow",
		"desc": "A ring of silk lanterns in every colour lights up round your half one by one and rises gently, glowing over your cheering army.",
		"swatch": [Color("ff4a3a"), Color("ffc83a"), Color("4ad87a"), Color("b85aff")]},
	"finale_lantern_release": {"name": "Lantern Flight", "rarity": "epic", "collection": "world_thailand", "act": "lantern_release",
		"desc": "Glowing paper lanterns lift off from among your army one after another and float up into the night sky.",
		"swatch": [Color("ffd27a"), Color("ff9a4a"), Color("1a1a40")]},
	"finale_fan_dance": {"name": "Fan Dance", "rarity": "epic", "collection": "world_korea", "act": "fan_dance",
		"desc": "Big folding fans in bright silk colours open one after another round your half like a dance, as petals swirl through them.",
		"swatch": [Color("ff6a9a"), Color("2ab08a"), Color("f0c030"), Color("2a5ab8")]},
	"finale_marigold_fiesta": {"name": "Piñata Burst", "rarity": "epic", "collection": "world_mexico", "act": "marigold",
		"desc": "A star piñata drops over your army and bursts into confetti and sweets while marigold petals pour down.",
		"swatch": [Color("ff8a1f"), Color("ff3d8a"), Color("2f8ae8"), Color("ffd23f")]},
	"finale_rangoli_bloom": {"name": "Rangoli Bloom", "rarity": "epic", "collection": "world_india", "act": "rangoli",
		"desc": "A giant rangoli blooms ring by ring across your half in pink, saffron and green, clay lamps flicker to life round it and golden sparks fly.",
		"swatch": [Color("ff3d8a"), Color("ff8a1f"), Color("27b86a"), Color("ffc04a")]},
	"finale_shadow_play": {"name": "Shadow Play", "rarity": "epic", "collection": "world_indonesia", "act": "shadow_play",
		"desc": "A great golden puppet of the shadow theatre rises over the middle of the board, glowing with lamplight and twirling as your army sways.",
		"swatch": [Color("e8b43a"), Color("b8282e"), Color("1f3a6a")]},
	"finale_kite_festival": {"name": "Kite Festival", "rarity": "epic", "collection": "world_malaysia", "act": "kite_festival",
		"desc": "Four moon kites rise on the wind round your half, swaying high in bold colours while hibiscus petals swirl and your army jumps for joy.",
		"swatch": [Color("1d3a8a"), Color("ffcf3f"), Color("e8243e"), Color("3ac8b8")]},
	"finale_firebird": {"name": "Firebird", "rarity": "epic", "collection": "world_russia", "act": "firebird",
		"desc": "The fairy-tale firebird sweeps over your army in a trail of golden sparks, circles up and bursts into light.",
		"swatch": [Color("ff6a1a"), Color("ffcf3f"), Color("d8342c")]},
	"finale_samba_parade": {"name": "Samba Parade", "rarity": "epic", "collection": "world_brazil", "act": "samba",
		"desc": "Plumed fans rise on both sides of your half and your army sambas to the drums under a storm of feathers and confetti.",
		"swatch": [Color("ff3d8a"), Color("ffcf1f"), Color("12a05a"), Color("1f6fd8")]},
	"finale_shrine_gate": {"name": "Petal Gate", "rarity": "epic", "collection": "world_japan", "act": "shrine_gate",
		"desc": "A great vermilion gate rises across the board, cherry petals pour through it and your army bows.",
		"swatch": [Color("e0442e"), Color("2b2326"), Color("ffc2da")]},
	"finale_bravo": {"name": "Bravissimo", "rarity": "epic", "collection": "world_italy", "act": "bravo",
		"desc": "Red velvet curtains part behind your army, BRAVO! rises in gold and roses fly in from the crowd while your pieces take their bows.",
		"swatch": [Color("a8182a"), Color("e8b43a"), Color("fbf6ea")]},
	"finale_musette": {"name": "Musette Waltz", "rarity": "epic", "collection": "world_france", "act": "musette",
		"desc": "An accordion floats up over your army squeezing out a waltz, notes drift through the air and your pieces turn in pairs under falling lavender.",
		"swatch": [Color("c8302a"), Color("fbf6ee"), Color("a486e0")]},
	"finale_flamenco": {"name": "Flamenco", "rarity": "epic", "collection": "world_spain", "act": "flamenco",
		"desc": "A Spanish guitar rises behind your army and strums while your pieces stomp out the rhythm in waves and red carnation petals fall.",
		"swatch": [Color("d8a058"), Color("c8102e"), Color("1d1a22")]},
	"finale_maypole": {"name": "Maypole Dance", "rarity": "epic", "collection": "world_uk", "act": "maypole",
		"desc": "A maypole springs up behind your army and its ribbons whirl round as your pieces skip and hop, under a shower of petals and bunting colours.",
		"swatch": [Color("e8344a"), Color("3a6ad8"), Color("f0c030"), Color("3aa85a")]},
	"finale_cuckoo": {"name": "Cuckoo Chorus", "rarity": "epic", "collection": "world_germany", "act": "cuckoo",
		"desc": "A big cuckoo clock rises behind your army and calls CUCKOO! three times, and your whole army hops on every call under falling fir needles.",
		"swatch": [Color("6a3a20"), Color("3a6a2a"), Color("e8b43a")]},
	"finale_tulip_bloom": {"name": "Tulip Bloom", "rarity": "epic", "collection": "world_netherlands", "act": "tulip_bloom",
		"desc": "Rows of tulips spring up across your half in a wave, red, yellow, pink and white, sway in the breeze and burst into petals as your army cheers.",
		"swatch": [Color("e8243a"), Color("ffd23f"), Color("ff7ab0"), Color("4a9a3a")]},
	"finale_ceili": {"name": "Céilí Dance", "rarity": "epic", "collection": "world_ireland", "act": "ceili",
		"desc": "A fiddle strikes up a reel behind your army and the pieces dance: rows skipping and swapping in turn as notes and green and gold confetti fly.",
		"swatch": [Color("1f7a4a"), Color("e8b84a"), Color("a8743a")]},
	"finale_dawn_balloons": {"name": "Dawn Balloons", "rarity": "epic", "collection": "world_turkey", "act": "dawn_balloons",
		"desc": "Hot-air balloons in bright stripes rise from among your army into a golden morning sky, their burners flaring, as your pieces jump to wave them off.",
		"swatch": [Color("e8342c"), Color("ffd23f"), Color("2a6ad8"), Color("ffb860")]},
	"finale_condor_flight": {"name": "Condor Flight", "rarity": "epic", "collection": "world_peru", "act": "condor_flight",
		"desc": "A great condor glides in low over the board on wings spread wide, banking this way and that, while your pieces hop and woven-colour confetti falls.",
		"swatch": [Color("2a2428"), Color("fbfaf6"), Color("c8306a"), Color("4a8ae0")]},
	"finale_tango_dip": {"name": "Tango Dip", "rarity": "epic", "collection": "world_argentina", "act": "tango_dip",
		"desc": "A bandoneón plays a tango behind your army and your pieces pair up, step sharply side to side and finish in a dramatic dip, under a shower of red rose petals.",
		"swatch": [Color("c8102e"), Color("1d1a22"), Color("e8c060"), Color("fbf6ee")]},
	"finale_blue_ribbon": {"name": "Blue Ribbon", "rarity": "epic", "collection": "world_usa", "act": "blue_ribbon",
		"desc": "A giant first-prize rosette spins down behind your army, its blue pleats and ribbon tails fluttering, and your pieces hop for joy under a shower of gold.",
		"swatch": [Color("2a5ad8"), Color("f6c02a"), Color("fbf8f0"), Color("d02a3a")]},
	"finale_autumn_whirl": {"name": "Autumn Whirl", "rarity": "epic", "collection": "world_canada", "act": "autumn_whirl",
		"desc": "A whirlwind of red, orange and gold maple leaves spins up round your army and swirls into the sky while your pieces twirl and hop.",
		"swatch": [Color("d8342a"), Color("f0702a"), Color("f6b62a"), Color("6a9a4a")]},
	"finale_steel_band": {"name": "Steel Band", "rarity": "epic", "collection": "world_caribbean", "act": "steel_band",
		"desc": "A row of steel pans pops up behind your army and rings out a calypso tune, notes bouncing from pan to pan, while your pieces sway and bright confetti flies.",
		"swatch": [Color("f0604a"), Color("d8dce4"), Color("f8c830"), Color("18a8b0")]},
	"finale_kookaburra_call": {"name": "Kookaburra Call", "rarity": "epic", "collection": "world_australia", "act": "kookaburra_call",
		"desc": "A gum branch swings up behind your army and three kookaburras perched on it throw back their heads and laugh, while your pieces hop along and gum leaves flutter down.",
		"swatch": [Color("8a6a4a"), Color("f4ecdc"), Color("3a7ab8"), Color("7a9a7a")]},
	"finale_geyser_burst": {"name": "Geyser Burst", "rarity": "epic", "collection": "world_nz", "act": "geyser_burst",
		"desc": "Three geysers shoot up one after another from little sinter mounds beyond your army, showering spray, while your pieces hop with every burst.",
		"swatch": [Color("eef8fc"), Color("4ac0c8"), Color("f2ece0"), Color("e8a048")]},
	"finale_lei_shower": {"name": "Lei Shower", "rarity": "epic", "collection": "world_polynesia", "act": "lei_shower",
		"desc": "Garlands of plumeria and hibiscus float down out of the sky and settle round your pieces one after another, while they sway and petals drift down.",
		"swatch": [Color("fbf6ee"), Color("ff9ab0"), Color("f8d040"), Color("38d0c8")]},
	"finale_lanterns_aglow": {"name": "Lanterns Aglow", "rarity": "epic", "collection": "world_morocco", "act": "lanterns_aglow",
		"desc": "Brass lanterns rise up just past your pieces and light one by one, glowing red, green and gold through their panes and scattering little stars of light, while the pieces sway.",
		"swatch": [Color("e0b040"), Color("e8343a"), Color("2aa86a"), Color("ffd890")]},
	"finale_great_migration": {"name": "Great Migration", "rarity": "epic", "collection": "world_kenya", "act": "great_migration",
		"desc": "A herd of wildebeest and zebras thunders across in front of your pieces in a cloud of golden dust, and the pieces jump as they gallop by.",
		"swatch": [Color("5a5458"), Color("f8f6f0"), Color("1e1c20"), Color("d8b450")]},
	"finale_drum_call": {"name": "Drum Call", "rarity": "epic", "collection": "world_nigeria", "act": "drum_call",
		"desc": "Big talking drums rise up just past your pieces and beat out a rhythm, squeezing and booming as rings of sound and notes burst out, and the pieces dance along.",
		"swatch": [Color("a8683a"), Color("f0dcb0"), Color("c8302a"), Color("2e4aa0")]},
	"finale_penguin_march": {"name": "Penguin March", "rarity": "epic", "collection": "world_south_africa", "act": "penguin_march",
		"desc": "A line of little penguins waddles out across the board in front of your pieces, stops to flap and hop with them, then belly-slides away in a splash.",
		"swatch": [Color("1e1c22"), Color("fbfaf6"), Color("f08aa0"), Color("3a90c8")]},
	"finale_highlife_jam": {"name": "Highlife Jam", "rarity": "epic", "collection": "world_ghana", "act": "highlife_jam",
		"desc": "A guitar, a trumpet, a pair of conga drums and a beaded gourd shaker pop up just past your pieces and play a bouncy highlife tune, notes flying, while the pieces dance.",
		"swatch": [Color("c8843a"), Color("f2c040"), Color("1a7a7a"), Color("d8342a")]},
	"finale_jebena_pour": {"name": "Jebena Pour", "rarity": "epic", "collection": "world_ethiopia", "act": "jebena_pour",
		"desc": "A big clay coffee pot rises just past your pieces, tips and pours a long stream of coffee into a row of little cups that pop up one by one, while sweet steam curls up and the pieces hop.",
		"swatch": [Color("2a2220"), Color("6a3a1e"), Color("fbfaf4"), Color("a82a6a")]},
	"finale_lemur_sunbathe": {"name": "Lemur Sunbathe", "rarity": "epic", "collection": "world_madagascar", "act": "lemur_sunbathe",
		"desc": "A row of ring-tailed lemurs pops up just past your pieces and sits back with arms spread wide to soak up the golden sun, tails curling, while the pieces sway in the warm glow.",
		"swatch": [Color("9a948e"), Color("fbfaf6"), Color("1e1c20"), Color("ffb850")]},
	"finale_dhow_regatta": {"name": "Dhow Regatta", "rarity": "epic", "collection": "world_arabia", "act": "dhow_regatta",
		"desc": "Wooden dhows with big billowing sails race across the water in front of your pieces, bobbing over the waves in a spray of foam, while the pieces cheer and hop.",
		"swatch": [Color("8a5a34"), Color("f2ead6"), Color("2a9aa0"), Color("e0b040")]},
}

## Particles are seen from the match camera, high above the board: sizes are scaled up by this.
const PARTICLE_SCALE := 1.7
const PARTY := [Color("ff4f8b"), Color("ffd23f"), Color("3d8bff"), Color("27c98f"), Color("8b5cf6"), Color("ff8a1f")]

var side := Ranks.WHITE
var slug := DEFAULT
var _board: Board3D
var _pieces: Array = []  # The winner's pieces, left to right.
var _done := false
var _skippable := false
var _center := Vector3.ZERO  # Middle of the winner's half (board space).
var _back := 1.0  # +1 when the winner's back edge is toward +z (white), -1 for black.
var _tweens: Array[Tween] = []


static func has(style: String) -> bool:
	return STYLES.has(style)


## Starts `style` for `winner` on `board`. The finale removes itself after it has finished.
static func play(board: Board3D, winner: String, style: String) -> FinaleFX:
	var fx := FinaleFX.new()
	fx.name = "Finale"
	fx.side = winner
	fx.slug = style if STYLES.has(style) else DEFAULT
	fx._board = board
	board.add_child(fx)
	fx._start()
	return fx


func is_running() -> bool:
	return not _done


## Ends the finale now: pieces back in place, effects fading out.
func skip() -> void:
	_end()


func _start() -> void:
	_back = 1.0 if side == Ranks.WHITE else -1.0
	_center = Vector3(0.0, 0.0, 2.0 * _back)
	_pieces = _board.pieces.values().filter(func(p: Piece3D) -> bool: return is_instance_valid(p) and p.side == side)
	_pieces.sort_custom(func(a: Piece3D, b: Piece3D) -> bool: return a.position.x < b.position.x or (a.position.x == b.position.x and a.position.z < b.position.z))
	call("_act_" + str(STYLES[slug]["act"]))
	get_tree().create_timer(DURATION).timeout.connect(_end)
	get_tree().create_timer(0.25).timeout.connect(func() -> void: _skippable = true)  # Not the click that ended the game.


func _unhandled_input(event: InputEvent) -> void:
	if _done or not _skippable:
		return
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		skip()


func _end() -> void:
	if _done:
		return
	_done = true
	for t: Tween in _tweens:
		if t.is_valid():
			t.kill()
	_tweens.clear()
	for piece: Piece3D in _pieces:
		if is_instance_valid(piece):
			var rig := piece.rig()
			rig.position = Vector3.ZERO
			rig.scale = Vector3.ONE
			rig.rotation = Vector3.ZERO
	for child in find_children("*", "CPUParticles3D", true, false):
		(child as CPUParticles3D).emitting = false
	var props := get_children().filter(func(c: Node) -> bool: return c is Node3D and not c is CPUParticles3D)
	if not props.is_empty():
		var fade := create_tween().set_parallel(true)
		for prop: Node3D in props:
			fade.tween_property(prop, "scale", Vector3.ONE * 0.01, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	finished.emit()
	get_tree().create_timer(1.6).timeout.connect(queue_free)


# --- Helpers ---------------------------------------------------------------------------------------

## A tween owned by this finale (killed when it ends or is skipped).
func _tween() -> Tween:
	var t := create_tween()
	_tweens.append(t)
	return t


func _after(seconds: float, callable: Callable) -> void:
	get_tree().create_timer(seconds).timeout.connect(func() -> void:
		if not _done and is_inside_tree():
			callable.call())


func _amount(n: int) -> int:
	return maxi(3, n / 2) if AmbienceFX.reduced else n


## One hop of a piece's rig: up `height`, squash on landing.
func _hop(piece: Piece3D, delay: float, height := 0.45, time := 0.42) -> void:
	if not is_instance_valid(piece):
		return
	var rig := piece.rig()
	var t := _tween()
	t.tween_interval(delay)
	t.tween_property(rig, "scale", Vector3(1.08, 0.88, 1.08), 0.06)
	t.tween_property(rig, "position:y", height, time * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(rig, "scale", Vector3(0.94, 1.1, 0.94), time * 0.3)
	t.tween_property(rig, "position:y", 0.0, time * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(rig, "scale", Vector3.ONE, time * 0.3)
	t.tween_property(rig, "scale", Vector3(1.1, 0.86, 1.1), 0.05)
	t.tween_property(rig, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A side-to-side sway (dance), `beats` times, each `beat` seconds.
func _sway(piece: Piece3D, delay: float, beats: int, beat: float, angle := 0.22, bounce := 0.12) -> void:
	if not is_instance_valid(piece):
		return
	var rig := piece.rig()
	var t := _tween()
	t.tween_interval(delay)
	for i in beats:
		var dir := 1.0 if i % 2 == 0 else -1.0
		t.tween_property(rig, "rotation:z", angle * dir, beat * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(rig, "position:y", bounce, beat * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.tween_property(rig, "position:y", 0.0, beat * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_property(rig, "rotation:z", 0.0, beat * 0.4)


func _particles(shape: String, amount: int, lifetime: float, size: float, colors: Array, at: Vector3) -> CPUParticles3D:
	var p := FxTextures.particles(shape, false, _amount(amount), lifetime, size * PARTICLE_SCALE)
	p.local_coords = false
	p.position = at
	FxTextures.random_angle(p, shape)
	p.color_ramp = FxTextures.gradient(colors)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	add_child(p)
	return p


## A one-shot burst of `shape` at `at`: speed, gravity (positive drifts up), spread.
func _burst(shape: String, at: Vector3, amount: int, colors: Array, speed := 2.0, gravity := -2.0, lifetime := 1.1, size := 0.18, spread := 180.0, rainbow := false) -> CPUParticles3D:
	var p := _particles(shape, amount, lifetime, size, colors, at)
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = spread
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0.0, gravity, 0.0)
	p.damping_min = 0.5
	p.damping_max = 1.5
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.5), Vector2(0.15, 1.0), Vector2(0.8, 0.9), Vector2(1.0, 0.0)])
	if rainbow:
		p.color_initial_ramp = FxTextures.rainbow()
	p.emitting = true
	return p


## A shower falling over the winner's half for `time` seconds.
func _rain(shape: String, amount: int, colors: Array, time: float, size := 0.16, rainbow := false, fall := -1.6) -> CPUParticles3D:
	var p := _particles(shape, amount, 2.0, size, colors, _center + Vector3(0.0, 3.4, 0.0))
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(4.4, 0.2, 1.9)
	p.direction = Vector3.DOWN
	p.spread = 25.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0.0, fall, 0.0)
	p.angular_velocity_min = -240.0
	p.angular_velocity_max = 240.0
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 1.0), Vector2(0.85, 1.0), Vector2(1.0, 0.0)])
	if rainbow:
		p.color_initial_ramp = FxTextures.rainbow()
	p.emitting = true
	_after(time, func() -> void: p.emitting = false)
	return p


## A firework: a rocket streaks up from behind the half and bursts at `top`.
func _firework(delay: float, x: float, top: float, colors: Array) -> void:
	_after(delay, func() -> void:
		var start := Vector3(x, 0.3, _center.z + 1.6 * _back)
		var rocket := Node3D.new()
		rocket.position = start
		add_child(rocket)
		var tail := FxTextures.particles("sparkle", false, _amount(18), 0.35, 0.12 * PARTICLE_SCALE)
		tail.local_coords = false
		tail.color_ramp = FxTextures.gradient([Color("fff6c8"), Color("ffcf3f"), Color("ff8a1f", 0.0)])
		tail.gravity = Vector3(0.0, -1.0, 0.0)
		tail.emitting = true
		rocket.add_child(tail)
		var peak := Vector3(x + randf_range(-0.4, 0.4), top, _center.z + randf_range(-0.6, 0.6))
		var t := _tween()
		t.tween_property(rocket, "position", peak, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_callback(func() -> void:
			tail.emitting = false
			_burst("sparkle", peak, 60, colors, 3.6, -1.2, 1.2, 0.24)
			_burst("dot", peak, 30, [Color.WHITE, colors[0]], 2.6, -1.6, 0.9, 0.14)
			_burst("glow_ring", peak, 1, [Color.WHITE, Color(colors[1], 0.4)], 0.0, 0.0, 0.5, 1.6)))


func _prop(key: String, parts: Array) -> Node3D:
	var node := PropKit.model(key, parts)
	add_child(node)
	return node


# --- Acts ----------------------------------------------------------------------------------------

func _act_jump() -> void:
	for i in _pieces.size():
		_hop(_pieces[i], i * 0.05, 0.5)
		_hop(_pieces[i], 1.05 + i * 0.05, 0.4)
	_burst("star", _center + Vector3(0.0, 0.6, 0.0), 18, [Color("ffffff"), Color("ffe58a"), Color("ffcf3f")], 3.0, -2.0, 1.0, 0.2)


func _act_confetti() -> void:
	for x: float in [-4.6, 4.6]:
		var cannon := _prop("finale_cannon", [
			PropKit.pt("8b5cf6", ShapeKit.cylinder(0.16, 0.2, 0.7, 16), Vector3(0, 0.35, 0)),
			PropKit.pt("ffd23f", ShapeKit.torus(0.13, 0.2, 16, 6), Vector3(0, 0.7, 0), Vector3.ZERO, 0.0),
			PropKit.pt("3d8bff", ShapeKit.cylinder(0.28, 0.32, 0.18, 16), Vector3(0, 0.0, 0)),
		])
		cannon.position = Vector3(x, 0.0, _center.z + 1.3 * _back)
		cannon.rotation = Vector3(-0.5 * _back, 0.0, 0.55 * signf(x))
		cannon.scale = Vector3.ONE * 0.01
		var t := _tween()
		t.tween_property(cannon, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		for k in 3:
			var when := 0.3 + k * 0.6
			_after(when, func() -> void:
				var mouth := cannon.position + Vector3(-0.35 * signf(x), 0.75, -0.2 * _back)
				var p := _burst("square", mouth, 70, [Color.WHITE, Color.WHITE], 5.0, -3.5, 1.8, 0.14, 25.0, true)
				p.direction = Vector3(-signf(x) * 0.8, 1.0, -0.4 * _back).normalized()
				var kick := _tween()
				kick.tween_property(cannon, "scale", Vector3(1.15, 0.85, 1.15), 0.05)
				kick.tween_property(cannon, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK))
	_rain("square", 70, [Color.WHITE, Color.WHITE], 2.0, 0.12, true)
	for i in _pieces.size():
		_hop(_pieces[i], 0.35 + i * 0.04, 0.4)


func _act_balloons() -> void:
	var picked := _pieces.slice(0, 12)
	for i in picked.size():
		var piece: Piece3D = picked[i]
		var color: Color = PARTY[i % PARTY.size()]
		var balloon := _prop("finale_balloon_%s" % color.to_html(false), [
			PropKit.pt(color.to_html(false), ShapeKit.sphere(0.22, 0.3), Vector3(0, 0.0, 0)),
			PropKit.pt(color.darkened(0.2).to_html(false), ShapeKit.cone(0.05, 0.07, 8), Vector3(0, -0.18, 0), Vector3(PI, 0, 0), 0.0),
			PropKit.pt("ffffff", ShapeKit.cylinder(0.006, 0.006, 0.55, 4), Vector3(0, -0.47, 0), Vector3.ZERO, 0.0),
		])
		var from := Vector3(piece.position.x, 0.8, piece.position.z)
		balloon.position = from
		balloon.scale = Vector3.ONE * 0.01
		var delay := randf_range(0.0, 0.5)
		var t := _tween()
		t.tween_interval(delay)
		t.tween_property(balloon, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(balloon, "position", from + Vector3(randf_range(-0.6, 0.6), 3.4, randf_range(-0.4, 0.4)), 1.9 - delay) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(balloon, "rotation:z", randf_range(-0.3, 0.3), 1.0)
		_hop(piece, delay + 0.1, 0.25, 0.35)


func _act_fireworks() -> void:
	_fireworks(PARTY)


func _act_gold_fireworks() -> void:
	_fireworks([Color("ffcf3f"), Color("ffffff"), Color("fff1b0"), Color("c0c8d8")])
	_rain("sparkle", 30, [Color("ffffff"), Color("ffe58a")], 2.2, 0.12, false, -0.6)


func _fireworks(palette: Array) -> void:
	for k in 6:
		var color: Color = palette[k % palette.size()]
		_firework(0.1 + k * 0.33, randf_range(-3.5, 3.5), randf_range(2.6, 3.6), [Color.WHITE, color, color.darkened(0.3)])
	for piece: Piece3D in _pieces:
		var t := _tween()
		var rig := piece.rig()
		t.tween_interval(randf_range(0.1, 0.4))
		t.tween_property(rig, "rotation:x", 0.35 * _back, 0.3)  # Looking up at the sky.
		t.tween_interval(1.4)
		t.tween_property(rig, "rotation:x", 0.0, 0.3)


func _act_conga() -> void:
	for i in _pieces.size():
		_sway(_pieces[i], i * 0.04, 6, 0.36)
	_rain("note", 26, [Color("ff2bd6"), Color("b84dff"), Color("3ad6ff")], 2.2, 0.3, false, 0.6)


func _act_fiesta() -> void:
	for i in _pieces.size():
		_sway(_pieces[i], i * 0.04, 6, 0.36, 0.18, 0.16)
	_rain("square", 60, [Color.WHITE, Color.WHITE], 2.2, 0.16, true, -1.0)
	for k in 3:
		_after(0.2 + k * 0.7, func() -> void:
			_burst("square", _center + Vector3(randf_range(-3.0, 3.0), 0.6, 0.0), 26, [Color.WHITE], 3.2, -3.5, 1.4, 0.14, 50.0, true))


func _act_wave() -> void:
	for pass_index in 2:
		for piece: Piece3D in _pieces:
			var column := piece.position.x + 4.0
			var delay := pass_index * 1.1 + column * 0.08
			var rig := piece.rig()
			var t := _tween()
			t.tween_interval(delay)
			t.tween_property(rig, "position:y", 0.55, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(rig, "scale", Vector3(0.92, 1.18, 0.92), 0.18)
			t.tween_property(rig, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.parallel().tween_property(rig, "scale", Vector3.ONE, 0.22)
		for column in 9:
			_after(pass_index * 1.1 + column * 0.08 + 0.12, func() -> void:
				_burst("sparkle", Vector3(column - 4.0, 1.0, _center.z), 5, [Color.WHITE, Color("bfeaff")], 1.2, -1.0, 0.6, 0.14))


func _act_parade() -> void:
	for piece: Piece3D in _pieces:
		var rig := piece.rig()
		var t := _tween()
		for beat in 6:
			var dir := 1.0 if beat % 2 == 0 else -1.0
			t.tween_property(rig, "rotation:z", 0.14 * dir, 0.12)
			t.parallel().tween_property(rig, "position:y", 0.14, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(rig, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(rig, "rotation:z", 0.0, 0.12)
	_rain("streak", 40, [Color("e8344e"), Color("ffd23f"), Color("3d8bff")], 2.2, 0.3, false, -1.2)


func _act_fizz() -> void:
	for piece: Piece3D in _pieces.slice(0, 14):
		var fountain := _particles("sparkle", 22, 0.9, 0.18, [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")],
			Vector3(piece.position.x, 0.7, piece.position.z))
		fountain.direction = Vector3.UP
		fountain.spread = 18.0
		fountain.initial_velocity_min = 2.0
		fountain.initial_velocity_max = 3.2
		fountain.gravity = Vector3(0.0, -3.0, 0.0)
		fountain.emitting = true
		_after(1.9, func() -> void: fountain.emitting = false)
		_sway(piece, randf_range(0.0, 0.3), 4, 0.5, 0.1, 0.06)
	_rain("bubble", 20, [Color("ffffff"), Color("fff6c8")], 2.0, 0.12, false, 0.8)


func _act_trophy() -> void:
	var trophy := ToppersLibrary.create("topper_trophy")
	add_child(trophy)
	# In front of the army (toward the middle of the board), big enough to tower over it.
	var rest := _center + Vector3(0.0, 0.55, -1.3 * _back)
	trophy.position = rest - Vector3(0.0, 1.8, 0.0)
	trophy.scale = Vector3.ONE * 3.6
	var t := _tween()
	t.tween_property(trophy, "position", rest, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(trophy, "rotation:y", TAU * 1.5, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_after(0.5, func() -> void:
		_burst("sparkle", rest + Vector3(0.0, 0.6, 0.0), 40, [Color("ffffff"), Color("ffe58a"), Color("ffcf3f")], 3.0, -1.0, 1.4, 0.2)
		var ring := _burst("ring", rest, 3, [Color("fff6c8"), Color("ffcf3f", 0.4)], 0.0, 0.0, 0.8, 1.6)
		ring.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.2), Vector2(1.0, 1.6)]))
	_rain("sparkle", 30, [Color("ffffff"), Color("ffe58a"), Color("ffcf3f")], 2.2, 0.14, false, -0.8)
	for i in _pieces.size():
		_hop(_pieces[i], 0.6 + i * 0.04, 0.45)


func _act_rainbow() -> void:
	var bands := [Color("ff4d6d"), Color("ff8a1f"), Color("ffd23f"), Color("4dd67a"), Color("3d8bff"), Color("8b5cf6")]
	var arch := Node3D.new()
	arch.position = _center + Vector3(0.0, 0.0, -0.4 * _back)
	add_child(arch)
	for b in bands.size():
		var band := MeshInstance3D.new()
		band.mesh = _arch(3.3 - b * 0.18, 3.3 - (b + 1) * 0.18)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = bands[b]
		band.material_override = m
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arch.add_child(band)
	# It grows up out of the board, then sparkles.
	arch.scale = Vector3(1.0, 0.01, 1.0)
	var t := _tween()
	t.tween_property(arch, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_after(0.6, func() -> void:
		for k in 5:
			var a := PI * (0.1 + 0.2 * k)
			_burst("sparkle", arch.position + Vector3(cos(a) * 3.2, sin(a) * 3.2, 0.0), 8, [Color.WHITE, Color("fff6c8")], 1.0, -0.5, 0.9, 0.18))
	_rain("sparkle", 24, [Color("ffffff"), Color("ffc2e0"), Color("bfeaff")], 2.2, 0.14, false, -0.4)
	for i in _pieces.size():
		_sway(_pieces[i], 0.2 + i * 0.03, 4, 0.5, 0.12, 0.1)


## A flat half-ring standing on the board (upright, facing the viewer): from `outer` to `inner`.
func _arch(outer: float, inner: float, segments := 40) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segments:
		var a0 := PI * i / float(segments)
		var a1 := PI * (i + 1) / float(segments)
		var o0 := Vector3(cos(a0) * outer, sin(a0) * outer, 0.0)
		var o1 := Vector3(cos(a1) * outer, sin(a1) * outer, 0.0)
		var n0 := Vector3(cos(a0) * inner, sin(a0) * inner, 0.0)
		var n1 := Vector3(cos(a1) * inner, sin(a1) * inner, 0.0)
		for v: Vector3 in [o0, o1, n1, o0, n1, n0]:
			st.add_vertex(v)
	return st.commit()


func _act_supernova() -> void:
	var core := _center + Vector3(0.0, 2.2, 0.0)
	_burst("glow_ring", core, 2, [Color("ffffff"), Color("ffd24a", 0.5)], 0.0, 0.0, 0.9, 2.4)
	_after(0.25, func() -> void:
		_burst("star", core, 60, [Color("ffffff"), Color("ffd24a"), Color("a58bff")], 5.0, -0.6, 1.6, 0.24)
		_burst("sparkle", core, 30, [Color("ffffff"), Color("c9b8ff")], 3.0, -0.4, 1.4, 0.16))
	_rain("star", 28, [Color("ffffff"), Color("ffd24a"), Color("a58bff")], 2.2, 0.16, false, -0.5)
	for i in _pieces.size():
		var rig := (_pieces[i] as Piece3D).rig()
		var t := _tween()
		t.tween_interval(0.15 + i * 0.03)
		t.tween_property(rig, "position:y", 0.7, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(rig, "rotation:y", TAU, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_interval(0.5)
		t.tween_property(rig, "position:y", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(rig, "rotation:y", 0.0, 0.01)


func _act_dragon() -> void:
	var head := _prop("finale_dragon_head", [
		PropKit.pt("d62828", ShapeKit.sphere(0.3, 0.42), Vector3(0, 0, 0)),
		PropKit.pt("ffcf3f", ShapeKit.cone(0.1, 0.3, 10), Vector3(-0.15, 0.3, 0), Vector3(0, 0, 0.4)),
		PropKit.pt("ffcf3f", ShapeKit.cone(0.1, 0.3, 10), Vector3(0.15, 0.3, 0), Vector3(0, 0, -0.4)),
		PropKit.pt("ffffff", ShapeKit.sphere(0.07), Vector3(-0.12, 0.08, 0.26), Vector3.ZERO, 0.0),
		PropKit.pt("ffffff", ShapeKit.sphere(0.07), Vector3(0.12, 0.08, 0.26), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.035), Vector3(-0.12, 0.08, 0.31), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.035), Vector3(0.12, 0.08, 0.31), Vector3.ZERO, 0.0),
		PropKit.pt("ffcf3f", ShapeKit.box(Vector3(0.36, 0.08, 0.24), 0.03), Vector3(0, -0.12, 0.2)),
	])
	var body: Array[Node3D] = [head]
	for i in (9 if not AmbienceFX.reduced else 6):
		var seg := _prop("finale_dragon_seg_%d" % (i % 2), [
			PropKit.pt("d62828" if i % 2 == 0 else "ffcf3f", ShapeKit.sphere(0.22, 0.3), Vector3.ZERO),
		])
		body.append(seg)
	var path := func(u: float) -> Vector3:
		var x := lerpf(-5.2, 5.2, u)
		return Vector3(x, 0.9 + 0.25 * sin(u * TAU * 2.0), _center.z + 0.8 * sin(u * TAU * 1.5))
	var weave := func(u: float) -> void:
		for k in body.size():
			var node := body[k]
			if not is_instance_valid(node):
				continue
			var at: Vector3 = path.call(clampf(u - k * 0.045, 0.0, 1.0))
			var ahead: Vector3 = path.call(clampf(u - k * 0.045 + 0.01, 0.0, 1.0))
			node.position = at
			if k == 0 and ahead.distance_to(at) > 0.001:
				node.look_at(global_transform * ahead, Vector3.UP, true)
	var t := _tween()
	t.tween_method(weave, 0.0, 1.25, DURATION - 0.1)
	for k in 5:
		_after(0.3 + k * 0.4, func() -> void:
			_burst("sparkle", Vector3(randf_range(-3.5, 3.5), 0.4, _center.z + randf_range(-1.0, 1.0)), 14,
				[Color("ffffff"), Color("ffcf3f"), Color("d62828")], 2.4, -2.5, 0.7, 0.14))
	for i in _pieces.size():
		_sway(_pieces[i], i * 0.03, 5, 0.42, 0.15, 0.1)


func _act_gifts() -> void:
	for piece: Piece3D in _pieces.slice(0, 12):
		_after(randf_range(0.1, 0.8), func() -> void:
			if is_instance_valid(piece):
				_burst("gift", Vector3(piece.position.x, 0.8, piece.position.z), 3, [Color("ffffff"), Color("ffffff")], 2.6, -4.0, 1.2, 0.36, 40.0, true)
				_burst("square", Vector3(piece.position.x, 0.8, piece.position.z), 12, [Color.WHITE], 2.0, -3.0, 0.9, 0.1, 60.0, true)
				_hop(piece, 0.0, 0.35, 0.36))
	_rain("snowflake", 40, [Color("ffffff"), Color("e6f6ff")], 2.2, 0.14, false, -0.8)


func _act_ghosts() -> void:
	for piece: Piece3D in _pieces.slice(0, 10):
		_after(randf_range(0.0, 0.7), func() -> void:
			if is_instance_valid(piece):
				var g := _burst("ghost", Vector3(piece.position.x, 0.6, piece.position.z), 3, [Color("ffffff"), Color("ffffff", 0.6)], 0.6, 1.4, 1.6, 0.5, 20.0)
				g.angular_velocity_min = 0.0
				g.angular_velocity_max = 0.0)
		_sway(piece, randf_range(0.0, 0.3), 5, 0.4, 0.2, 0.08)
	var bats := _particles("bat", 18, 1.6, 0.26, [Color("4a2a6e"), Color("2b1740")], _center + Vector3(0.0, 1.0, 0.0))
	bats.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bats.emission_box_extents = Vector3(3.5, 0.3, 1.5)
	bats.direction = Vector3.UP
	bats.spread = 60.0
	bats.initial_velocity_min = 1.0
	bats.initial_velocity_max = 2.0
	bats.gravity = Vector3(0.0, 0.5, 0.0)
	bats.emitting = true
	_after(1.8, func() -> void: bats.emitting = false)


func _act_hearts() -> void:
	_rain("heart", 50, [Color("ffc2d8"), Color("ff6f9f"), Color("ff3b6e")], 2.2, 0.22, false, -1.0)
	for i in _pieces.size():
		_sway(_pieces[i], i * 0.03, 4, 0.5, 0.15, 0.1)
		if i % 3 == 0:
			var piece: Piece3D = _pieces[i]
			_after(0.3 + i * 0.05, func() -> void:
				if is_instance_valid(piece):
					_burst("heart", Vector3(piece.position.x, 0.8, piece.position.z), 6, [Color("ffc2d8"), Color("ff3b6e")], 1.4, 1.0, 1.0, 0.2, 50.0))


# --- More helpers ----------------------------------------------------------------------------------

## A point from the middle of the winner's half toward the middle of the board (and past it).
func _toward_middle(dist: float) -> Vector3:
	return _center + Vector3(0.0, 0.0, -dist * _back)


## Props are built facing +z (the white winner's camera): this turns one to face the winner.
func _face(node: Node3D) -> void:
	node.rotation.y = 0.0 if _back > 0.0 else PI


## Pops `node` up from nothing after `delay`.
func _grow(node: Node3D, delay: float, time := 0.3, size := Vector3.ONE) -> void:
	node.scale = Vector3.ONE * 0.01
	var t := _tween()
	t.tween_interval(delay)
	t.tween_property(node, "scale", size, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Moves `node` along `path` (u 0..1 -> position) over `time` after `delay`, nose (+z) first if
## `steer`.
func _fly(node: Node3D, path: Callable, delay: float, time: float, steer := false) -> void:
	var t := _tween()
	t.tween_interval(delay)
	t.tween_method(func(u: float) -> void:
		if not is_instance_valid(node):
			return
		var at: Vector3 = path.call(u)
		node.position = at
		if steer:
			var ahead: Vector3 = path.call(minf(u + 0.02, 1.0))
			if u < 0.98 and ahead.distance_to(at) > 0.0005:
				node.look_at(global_transform * ahead, Vector3.UP, true), 0.0, 1.0, time)


## Big comic-style text (a Label3D facing the winner).
func _label(text: String, color: Color, outline: Color, height: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = CosmeticLibrary.display_font()
	label.font_size = 96
	label.pixel_size = height / 96.0
	label.outline_size = 22
	label.modulate = color
	label.outline_modulate = outline
	label.double_sided = false
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return label


## A glowing column of light over `at` that fades out (lightning, a spotlight, an energy pillar).
func _flash(at: Vector3, color: Color, time: float, width := 0.8, height := 4.0) -> void:
	var beam := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(width, height)
	beam.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.albedo_texture = FxTextures.texture("beam")
	m.albedo_color = color
	beam.material_override = m
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = at + Vector3(0.0, height * 0.5, 0.0)
	add_child(beam)
	var t := _tween()
	t.tween_property(m, "albedo_color:a", 0.0, time).from(1.0)


## A gradient that picks one of `colors` per particle (no blends between them).
func _palette(colors: Array) -> Gradient:
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offsets := PackedFloat32Array()
	var list := PackedColorArray()
	for i in colors.size():
		offsets.append(float(i) / colors.size())
		list.append(colors[i])
	g.offsets = offsets
	g.colors = list
	return g


## A quick shiver, as if the board just shook.
func _shake(piece: Piece3D, delay: float) -> void:
	if not is_instance_valid(piece):
		return
	var rig := piece.rig()
	var t := _tween()
	t.tween_interval(delay)
	for k in 4:
		t.tween_property(rig, "rotation:z", 0.12 * (1.0 if k % 2 == 0 else -1.0) * (1.0 - k * 0.2), 0.04)
	t.tween_property(rig, "rotation:z", 0.0, 0.05)


## A bow toward the other side and back up.
func _bow(piece: Piece3D, delay: float, depth := 0.55, hold := 0.12) -> void:
	if not is_instance_valid(piece):
		return
	var rig := piece.rig()
	var t := _tween()
	t.tween_interval(delay)
	t.tween_property(rig, "rotation:x", -depth, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_interval(hold)
	t.tween_property(rig, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Pieces' spots as emission points (one emitter for the whole army).
func _army_points(height: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for piece: Piece3D in _pieces:
		if is_instance_valid(piece):
			points.append(Vector3(piece.position.x, height, piece.position.z) - _center)
	return points


# --- More acts -------------------------------------------------------------------------------------

func _act_bow() -> void:
	for pass_index in 2:
		for piece: Piece3D in _pieces:
			_bow(piece, 0.15 + pass_index * 1.15 + (piece.position.x + 4.0) * 0.06, 0.75)
	_rain("petal", 46, [Color("ffd1dc"), Color("ff4f7b"), Color("c8102e")], 2.3, 0.2, false, -1.0)
	_after(0.5, func() -> void:
		_burst("sparkle", _center + Vector3(0.0, 1.2, 0.0), 24, [Color.WHITE, Color("ffe58a")], 2.2, -1.0, 1.0, 0.18))


func _act_bubbles() -> void:
	var p := _particles("bubble", 70, 2.0, 0.2, [Color("ffffff"), Color("e8f8ff"), Color("ffc2e0", 0.6)], _center + Vector3(0.0, 0.2, 0.0))
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(4.2, 0.1, 1.6)
	p.direction = Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.4
	p.gravity = Vector3(0.0, 0.5, 0.0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.7
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.3), Vector2(0.2, 1.0), Vector2(0.9, 1.0), Vector2(1.0, 0.0)])
	p.emitting = true
	_after(2.0, func() -> void: p.emitting = false)
	for k in 7:
		_after(0.5 + k * 0.27, func() -> void:
			_burst("ring", _center + Vector3(randf_range(-3.5, 3.5), randf_range(1.2, 2.6), randf_range(-1.0, 1.0)), 2,
				[Color.WHITE, Color("e8f8ff", 0.3)], 0.0, 0.0, 0.3, 0.4))
	for i in _pieces.size():
		_sway(_pieces[i], i * 0.03, 5, 0.45, 0.12, 0.14)


func _act_planes() -> void:
	var colors := ["ffffff", "ffe14d", "8fd8ff"]
	var picked: Array = []
	for i in range(0, _pieces.size(), 2):
		picked.append(_pieces[i])
	picked = picked.slice(0, 8)
	for i in picked.size():
		var piece: Piece3D = picked[i]
		var color: String = colors[i % colors.size()]
		var plane := _prop("finale_paper_plane_%s" % color, [
			PropKit.pt(color, ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.26), Vector2(-0.2, -0.17), Vector2(-0.01, -0.13)]), 0.012, 0.004), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0)),
			PropKit.pt(color, ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.26), Vector2(0.01, -0.13), Vector2(0.2, -0.17)]), 0.012, 0.004), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0)),
			PropKit.pt("e8344e", ShapeKit.prism(PackedVector2Array([Vector2(0.26, 0.0), Vector2(-0.17, 0.0), Vector2(-0.12, -0.07)]), 0.012, 0.004), Vector3.ZERO, Vector3(0.0, -PI / 2.0, 0.0)),
		])
		var start := Vector3(piece.position.x, 0.75, piece.position.z)
		plane.position = start
		var turn := 1.0 if i % 2 == 0 else -1.0
		var launch := 0.12 + i * 0.11
		var path := func(u: float) -> Vector3:
			# Up in a wide, looping glide over the army.
			var a := u * TAU * 0.9 * turn
			return start + Vector3(sin(a) * 1.6, 0.25 + 1.5 * sin(minf(u * 1.4, 1.0) * PI * 0.5) + 0.25 * sin(u * TAU * 2.0), -(1.0 - cos(a)) * 1.1 * _back)
		_grow(plane, launch, 0.15, Vector3.ONE * 1.7)
		_fly(plane, path, launch, 2.3 - launch, true)
		_hop(piece, maxf(launch - 0.12, 0.0), 0.3, 0.32)
	_rain("sparkle", 18, [Color("ffffff"), Color("bfeaff")], 2.0, 0.12, false, -0.4)


func _act_hats() -> void:
	var picked: Array = []
	for i in range(1, _pieces.size(), 2):
		picked.append(_pieces[i])
	for i in mini(picked.size(), 7):
		var piece: Piece3D = picked[i]
		var hat := _prop("finale_cowboy_hat", [
			PropKit.pt("a0642a", ShapeKit.lathe(PackedVector2Array([Vector2(0.34, 0.05), Vector2(0.3, 0.02), Vector2(0.2, 0.0), Vector2(0.2, 0.0)]), 20), Vector3.ZERO),
			PropKit.pt("a0642a", ShapeKit.cylinder(0.14, 0.18, 0.2, 16), Vector3(0.0, 0.1, 0.0)),
			PropKit.pt("1d1736", ShapeKit.torus(0.15, 0.19, 18, 5), Vector3(0.0, 0.03, 0.0), Vector3.ZERO, 0.0),
		])
		var from := Vector3(piece.position.x, 0.7, piece.position.z)
		hat.position = from
		var delay := 0.1 + i * 0.12
		var top := randf_range(2.0, 2.8)
		var drift := Vector3(randf_range(-0.6, 0.6), 0.0, randf_range(-0.5, 0.2))
		var spins := randf_range(2.0, 3.0) * (1.0 if i % 2 == 0 else -1.0)
		_grow(hat, delay, 0.12)
		var t := _tween()
		t.tween_interval(delay)
		t.tween_method(func(u: float) -> void:
			hat.position = from + drift * u + Vector3(0.0, top * 4.0 * u * (1.0 - u), 0.0)
			hat.rotation = Vector3(0.6 * sin(u * TAU * 1.5), spins * TAU * u, 0.3 * sin(u * TAU)), 0.0, 1.0, 1.5)
		_hop(piece, delay, 0.45, 0.4)
	# A tumbleweed rolls across in front of the army.
	var weed := _prop("finale_tumbleweed", [
		PropKit.pt("c89a5a", ShapeKit.sphere(0.28, -1.0, 12), Vector3.ZERO),
		PropKit.pt("8a5a2a", ShapeKit.torus(0.24, 0.3, 16, 4), Vector3.ZERO, Vector3(0.6, 0.0, 0.0), 0.0),
		PropKit.pt("8a5a2a", ShapeKit.torus(0.24, 0.3, 16, 4), Vector3.ZERO, Vector3(0.0, 0.0, 1.2), 0.0),
		PropKit.pt("8a5a2a", ShapeKit.torus(0.24, 0.3, 16, 4), Vector3.ZERO, Vector3(1.4, 0.5, 0.0), 0.0),
	])
	var lane := _toward_middle(1.5).z
	_fly(weed, func(u: float) -> Vector3: return Vector3(lerpf(-5.5, 5.5, u), 0.28 + 0.35 * absf(sin(u * PI * 4.0)), lane), 0.2, 2.2)
	var roll := _tween()
	roll.tween_property(weed, "rotation:z", -TAU * 3.0, 2.4).from(0.0)
	_rain("puff", 12, [Color("f6e7c8", 0.7), Color("d9b98a", 0.3)], 2.0, 0.3, false, 0.2)


func _act_highscore() -> void:
	# Blocky 8-bit jumps: the height snaps from step to step, no in-betweens.
	for i in _pieces.size():
		var rig := (_pieces[i] as Piece3D).rig()
		var t := _tween()
		t.tween_interval(0.1 + (i % 3) * 0.1)
		for jump in 2:
			for y: float in [0.16, 0.32, 0.44, 0.32, 0.16, 0.0]:
				t.tween_callback(func() -> void: rig.position.y = y)
				t.tween_interval(0.075)
			t.tween_interval(0.25)
	var title := _label("HIGH SCORE!", Color("4dffb0"), Color("1d1736"), 0.55)
	title.position = _toward_middle(1.6) + Vector3(0.0, 2.3, 0.0)
	_face(title)
	add_child(title)
	_grow(title, 0.3, 0.25)
	var blink := _tween()
	blink.tween_interval(0.6)
	for k in 6:
		blink.tween_callback(func() -> void: title.modulate = Color("ffd23f") if k % 2 == 0 else Color("4dffb0"))
		blink.tween_interval(0.2)
	for k in 5:
		var piece: Piece3D = _pieces[(k * 3 + 1) % _pieces.size()]
		var up := _label("BONUS!", Color("ffd23f"), Color("1d1736"), 0.3)
		up.position = Vector3(piece.position.x, 1.0, piece.position.z)
		_face(up)
		add_child(up)
		up.scale = Vector3.ONE * 0.01
		var t := _tween()
		t.tween_interval(0.35 + k * 0.3)
		t.tween_property(up, "scale", Vector3.ONE, 0.01)
		t.tween_callback(func() -> void:
			_burst("coin", up.position, 6, [Color("fff1b0"), Color("ffcf3f")], 2.0, -4.0, 0.8, 0.16, 50.0))
		t.tween_property(up, "position:y", 1.9, 0.6)
		t.parallel().tween_property(up, "modulate:a", 0.0, 0.6).set_delay(0.2)
	var squares := _rain("square", 50, [Color.WHITE, Color.WHITE], 2.2, 0.14, false, -1.4)
	squares.color_initial_ramp = _palette([Color("ff4d6d"), Color("4dffb0"), Color("6f8bff"), Color("ffd23f")])
	squares.angle_min = 0.0
	squares.angle_max = 0.0
	squares.angular_velocity_min = 0.0
	squares.angular_velocity_max = 0.0


func _act_laurel() -> void:
	var parts := [PropKit.pt("6b8a3a", ShapeKit.torus(0.84, 0.94, 40, 6), Vector3.ZERO)]
	var leaf := PackedVector2Array()
	for k in 12:
		var a := TAU * k / 12.0
		leaf.append(Vector2(cos(a) * 0.075, sin(a) * 0.17))
	var shape := ShapeKit.prism(leaf, 0.025, 0.008)
	for i in 22:
		var a := TAU * i / 22.0
		for ring: float in [-1.0, 1.0]:
			var basis := Basis(Vector3.UP, -a) * Basis(Vector3.UP, ring * 0.45) * Basis(Vector3.RIGHT, PI / 2.0)
			parts.append(PropKit.pt("7ab04a" if (i + int(ring > 0.0)) % 2 == 0 else "5a8a2a", shape,
				Vector3(cos(a), 0.0, sin(a)) * (0.89 + ring * 0.09), basis.get_euler(), 0.012))
	parts.append(PropKit.pt("e8344e", ShapeKit.box(Vector3(0.12, 0.4, 0.03), 0.03, 0.01), Vector3(-0.08, -0.15, 0.95), Vector3(0.0, 0.0, 0.35)))
	parts.append(PropKit.pt("e8344e", ShapeKit.box(Vector3(0.12, 0.4, 0.03), 0.03, 0.01), Vector3(0.08, -0.15, 0.95), Vector3(0.0, 0.0, -0.35)))
	var wreath := _prop("finale_laurel_wreath", parts)
	var rest := _center + Vector3(0.0, 2.1, -0.3 * _back)
	wreath.position = rest + Vector3(0.0, 3.0, 0.0)
	wreath.scale = Vector3.ONE * 1.5
	wreath.rotation = Vector3(0.45 * _back, 0.0, 0.0)  # Tipped toward the winner, so it reads as a ring.
	var t := _tween()
	t.tween_property(wreath, "position", rest, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(wreath, "position:y", rest.y + 0.12, 0.6).set_trans(Tween.TRANS_SINE)
	t.tween_property(wreath, "position:y", rest.y, 0.6).set_trans(Tween.TRANS_SINE)
	_after(0.9, func() -> void:
		_burst("sparkle", rest, 30, [Color("ffffff"), Color("fff6c8"), Color("ffcf3f")], 2.6, -0.6, 1.0, 0.18)
		_burst("glow_ring", rest, 1, [Color("ffffff"), Color("ffcf3f", 0.3)], 0.0, 0.0, 0.6, 2.4))
	_rain("leaf", 40, [Color("b8e07a"), Color("7ab04a"), Color("5a8a2a")], 2.3, 0.18, false, -0.8)
	for i in _pieces.size():
		_hop(_pieces[i], 0.95 + i * 0.03, 0.42)


func _act_fireflies() -> void:
	var p := FxTextures.particles("sparkle", false, _amount(130), 2.0, 0.34 * PARTICLE_SCALE)
	p.local_coords = false
	p.position = _center + Vector3(0.0, 0.25, 0.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(4.4, 0.2, 1.8)
	p.direction = Vector3.UP
	p.spread = 40.0
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.7
	p.gravity = Vector3(0.0, 0.2, 0.0)
	p.tangential_accel_min = -0.6
	p.tangential_accel_max = 0.6
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	# Blinking: bright, dim, bright, gone.
	p.color_ramp = FxTextures.gradient([Color("f4ff8a"), Color("c8e830"), Color("6a9a2a", 0.3), Color("d8f040"), Color("8ac43a", 0.35), Color("c8e830"), Color("6a9a2a", 0.0)], false)
	p.emitting = true
	add_child(p)
	_after(2.0, func() -> void: p.emitting = false)
	# The swarm gathers into a glowing ring over the army, then scatters.
	_after(1.0, func() -> void:
		var ring := _burst("sparkle", _center + Vector3(0.0, 1.9, 0.0), 50, [Color("f4ff8a"), Color("c8e830"), Color("6a9a2a", 0.0)], 2.4, 0.3, 1.3, 0.26, 180.0)
		ring.flatness = 0.9
		_burst("glow_ring", _center + Vector3(0.0, 1.9, 0.0), 1, [Color("fbffd0"), Color("c8e830", 0.3)], 0.0, 0.0, 0.9, 3.0))
	for i in _pieces.size():
		_sway(_pieces[i], i * 0.05, 4, 0.55, 0.1, 0.08)


func _act_pow() -> void:
	var words := ["POW!", "WOW!", "BAM!", "YES!", "ZAP!", "WIN!"]
	for k in words.size():
		_after(0.15 + k * 0.33, func() -> void:
			var at := _center + Vector3(randf_range(-3.0, 3.0) if k > 0 else 0.0, randf_range(1.3, 2.0), randf_range(-0.8, 0.6) * _back)
			var color := "ffe14d" if k % 2 == 0 else "ff8ac0"
			var burst := _prop("finale_comic_burst_%s" % color, [
				PropKit.pt(color, ShapeKit.prism(InsigniaFactory.star_polygon(12, 0.78, 0.52), 0.06, 0.02), Vector3.ZERO, Vector3.ZERO, 0.03),
			])
			burst.position = at
			_face(burst)
			burst.rotation.z = randf_range(-0.3, 0.3)
			var word := _label(str(words[k]), Color("e8344e") if k % 2 == 0 else Color("2f6bd8"), Color("ffffff"), 0.42)
			word.position = Vector3(0.0, 0.0, 0.05)
			burst.add_child(word)
			_grow(burst, 0.0, 0.18)
			_burst("star", at, 12, [Color("ffffff"), Color("ffe14d"), Color("ff8a1f")], 3.0, -2.0, 0.6, 0.14)
			for piece: Piece3D in _pieces:
				if absf(piece.position.x - at.x) < 1.6:
					_hop(piece, 0.0, 0.32, 0.3))
	_rain("streak", 20, [Color("ffffff"), Color("ffe14d")], 2.0, 0.3, false, -2.0)


func _act_shuffle() -> void:
	for piece: Piece3D in _pieces:
		var rig := piece.rig()
		var t := _tween()
		t.tween_interval(randf_range(0.0, 0.12))
		t.tween_property(rig, "rotation:x", -0.28, 0.25)  # Hunched toward the other side.
		for beat in 6:
			var dir := 1.0 if beat % 2 == 0 else -1.0
			t.tween_property(rig, "rotation:z", 0.26 * dir, 0.17).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(rig, "position:x", 0.08 * dir, 0.17)
			t.parallel().tween_property(rig, "position:y", 0.08, 0.1).set_ease(Tween.EASE_OUT)
			t.tween_property(rig, "position:y", 0.0, 0.17).set_ease(Tween.EASE_IN)
		t.tween_property(rig, "rotation", Vector3.ZERO, 0.2)
		t.parallel().tween_property(rig, "position:x", 0.0, 0.2)
	var fog := _particles("puff", 44, 2.0, 0.75, [Color("d4f5a0", 0.0), Color("9acd5a", 0.6), Color("4a6a2a", 0.0)], _center + Vector3(0.0, 0.15, 0.0))
	fog.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fog.emission_box_extents = Vector3(4.6, 0.05, 1.9)
	fog.direction = Vector3(1.0, 0.1, 0.0)
	fog.spread = 30.0
	fog.initial_velocity_min = 0.2
	fog.initial_velocity_max = 0.5
	fog.gravity = Vector3(0.0, 0.05, 0.0)
	fog.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.5), Vector2(0.5, 1.2), Vector2(1.0, 0.9)])
	fog.emitting = true
	_after(2.0, func() -> void: fog.emitting = false)
	for i in 8:
		var hand := _prop("finale_zombie_hand", _hand_parts())
		# Out of the empty ground just in front of the army.
		hand.position = _toward_middle(1.5 + (0.25 if i % 2 == 0 else -0.1)) + Vector3(lerpf(-3.8, 3.8, i / 7.0), -0.7, 0.0)
		_face(hand)
		var t := _tween()
		t.tween_interval(0.2 + i * 0.1)
		t.tween_property(hand, "position:y", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_callback(func() -> void:
			_burst("puff", hand.position + Vector3(0.0, 0.1, 0.0), 6, [Color("c4a878"), Color("8a6a3e", 0.5)], 1.0, -1.5, 0.6, 0.22))
		for wave in 3:
			t.tween_property(hand, "rotation:z", 0.3 * (1.0 if wave % 2 == 0 else -1.0), 0.22).set_trans(Tween.TRANS_SINE)
		t.tween_property(hand, "rotation:z", 0.0, 0.2)


func _hand_parts() -> Array:
	var parts := [
		PropKit.pt("6a5a8a", ShapeKit.cylinder(0.09, 0.1, 0.2, 10), Vector3(0.0, 0.1, 0.0)),
		PropKit.pt("8acd5a", ShapeKit.cylinder(0.065, 0.075, 0.35, 10), Vector3(0.0, 0.35, 0.0)),
		PropKit.pt("8acd5a", ShapeKit.box(Vector3(0.18, 0.17, 0.07), 0.04, 0.02), Vector3(0.0, 0.58, 0.0)),
		PropKit.pt("8acd5a", ShapeKit.capsule(0.025, 0.13, 8), Vector3(-0.1, 0.62, 0.0), Vector3(0.0, 0.0, 0.7)),
	]
	for k in 4:
		parts.append(PropKit.pt("8acd5a", ShapeKit.capsule(0.024, 0.15 - absf(k - 1.5) * 0.02, 8), Vector3(-0.06 + k * 0.04, 0.72, 0.0), Vector3(0.0, 0.0, 0.08 - k * 0.05)))
	return parts


func _act_garden() -> void:
	var colors := ["ff7ab0", "ffd23f", "b84dff", "ff8a1f"]
	for i in 12:
		var color: String = colors[i % colors.size()]
		var flower := _prop("finale_flower_%s" % color, _flower_parts(color))
		var x := lerpf(-4.0, 4.0, (i % 6) / 5.0) + (0.5 if i < 6 else -0.5)
		flower.position = _center + Vector3(x, 0.0, (0.5 if i < 6 else -1.5) * _back + randf_range(-0.15, 0.15))
		flower.rotation.y = randf_range(-0.6, 0.6)
		var t := _tween()
		flower.scale = Vector3(0.9, 0.01, 0.9)
		t.tween_interval(0.15 + i * 0.09)
		t.tween_property(flower, "scale", Vector3.ONE * 1.5, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_callback(func() -> void:
			_burst("petal", flower.position + Vector3(0.0, 1.0, 0.0), 6, [Color.WHITE, Color(color)], 1.2, -0.8, 0.9, 0.14))
	_rain("flower", 26, [Color("ffffff"), Color("ffd1ea"), Color("ffe58a")], 2.2, 0.16, false, -0.6)
	for i in _pieces.size():
		_sway(_pieces[i], 0.2 + i * 0.03, 4, 0.5, 0.14, 0.08)


func _flower_parts(color: String) -> Array:
	var parts := [
		PropKit.pt("3fa85a", ShapeKit.cylinder(0.025, 0.03, 0.6, 6), Vector3(0.0, 0.3, 0.0), Vector3.ZERO, 0.012),
		PropKit.pt("5fbf5a", ShapeKit.sphere(0.1, 0.03, 10), Vector3(0.09, 0.25, 0.0), Vector3(0.0, 0.0, -0.5), 0.01),
		PropKit.pt("ffd23f" if color != "ffd23f" else "ff8a1f", ShapeKit.sphere(0.07), Vector3(0.0, 0.66, 0.04), Vector3.ZERO, 0.012),
	]
	for k in 6:
		var a := TAU * k / 6.0
		parts.append(PropKit.pt(color, ShapeKit.sphere(0.075, 0.05, 10), Vector3(cos(a) * 0.11, 0.66 + sin(a) * 0.11, 0.0), Vector3(PI / 2.0, 0.0, 0.0), 0.012))
	return parts


func _act_medal() -> void:
	var medal := _prop("finale_medal", [
		PropKit.pt("e8344e", ShapeKit.box(Vector3(0.18, 1.1, 0.03), 0.02, 0.01), Vector3(-0.18, -0.55, 0.0)),
		PropKit.pt("ffffff", ShapeKit.box(Vector3(0.18, 1.1, 0.03), 0.02, 0.01), Vector3(0.0, -0.55, 0.0)),
		PropKit.pt("2f6bd8", ShapeKit.box(Vector3(0.18, 1.1, 0.03), 0.02, 0.01), Vector3(0.18, -0.55, 0.0)),
		PropKit.pt("ffcf3f", ShapeKit.cylinder(0.5, 0.5, 0.1, 32), Vector3(0.0, -1.5, 0.0), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("e0a520", ShapeKit.torus(0.44, 0.52, 32, 6), Vector3(0.0, -1.5, 0.04), Vector3(PI / 2.0, 0.0, 0.0), 0.0),
		PropKit.pt("fff1b0", ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.3, 0.13), 0.06, 0.02), Vector3(0.0, -1.5, 0.06)),
	])
	var rest := _toward_middle(1.2) + Vector3(0.0, 3.2, 0.0)
	medal.position = rest + Vector3(0.0, 3.0, 0.0)
	medal.scale = Vector3.ONE * 1.3
	_face(medal)
	var t := _tween()
	t.tween_property(medal, "position", rest, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Swinging on its ribbon.
	t.tween_property(medal, "rotation:z", 0.22, 0.35).set_trans(Tween.TRANS_SINE)
	t.tween_property(medal, "rotation:z", -0.16, 0.45).set_trans(Tween.TRANS_SINE)
	t.tween_property(medal, "rotation:z", 0.08, 0.4).set_trans(Tween.TRANS_SINE)
	t.tween_property(medal, "rotation:z", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	_after(0.6, func() -> void:
		_burst("sparkle", rest + Vector3(0.0, -1.95, 0.0), 30, [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")], 2.6, -0.8, 1.0, 0.18))
	for piece: Piece3D in _pieces:
		var rig := piece.rig()
		var s := _tween()
		s.tween_interval(0.5)
		s.tween_property(rig, "rotation:x", 0.16, 0.15)  # Standing to attention.
		s.tween_interval(0.9)
		s.tween_property(rig, "rotation:x", 0.0, 0.15)
		_hop(piece, 1.75 + randf_range(0.0, 0.2), 0.4)
	_rain("star", 22, [Color("ffffff"), Color("ffe58a")], 2.0, 0.14, false, -0.6)


func _act_moon() -> void:
	var moon := _prop("finale_full_moon", [
		PropKit.pt("fff6c8|g0.5", ShapeKit.sphere(1.25, -1.0, 32), Vector3.ZERO, Vector3.ZERO, 0.03),
		PropKit.pt("e8dcb0", ShapeKit.sphere(0.25, 0.08, 12), Vector3(-0.4, 0.35, 1.13), Vector3(PI / 2.0 - 0.3, 0.0, 0.3), 0.0),
		PropKit.pt("e8dcb0", ShapeKit.sphere(0.18, 0.06, 12), Vector3(0.45, -0.2, 1.15), Vector3(PI / 2.0 + 0.15, 0.0, -0.35), 0.0),
		PropKit.pt("e8dcb0", ShapeKit.sphere(0.13, 0.05, 12), Vector3(0.1, 0.65, 1.07), Vector3(PI / 2.0 - 0.5, 0.0, 0.0), 0.0),
	])
	var rest := _toward_middle(4.0) + Vector3(0.0, 1.9, 0.0)
	moon.position = rest - Vector3(0.0, 3.0, 0.0)
	_face(moon)
	var t := _tween()
	t.tween_property(moon, "position", rest, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var bats := _particles("bat", 22, 1.6, 0.28, [Color("4a2a6e"), Color("2b1740")], rest + Vector3(-4.5, -0.6, 1.0 * _back))
	bats.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bats.emission_box_extents = Vector3(0.3, 0.8, 0.6)
	bats.direction = Vector3(1.0, 0.15, 0.0)
	bats.spread = 15.0
	bats.initial_velocity_min = 4.0
	bats.initial_velocity_max = 6.0
	bats.gravity = Vector3(0.0, 0.4, 0.0)
	bats.angle_min = 0.0
	bats.angle_max = 0.0
	bats.emitting = false
	_after(0.7, func() -> void: bats.emitting = true)
	_after(2.1, func() -> void: bats.emitting = false)
	var mist := _particles("puff", 24, 2.0, 0.5, [Color("e3d6ff", 0.0), Color("8b5cf6", 0.35), Color("2b1740", 0.0)], _center + Vector3(0.0, 0.15, 0.0))
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(4.6, 0.05, 1.9)
	mist.initial_velocity_min = 0.1
	mist.initial_velocity_max = 0.3
	mist.emitting = true
	_after(2.0, func() -> void: mist.emitting = false)
	for i in _pieces.size():
		_sway(_pieces[i], 0.3 + i * 0.03, 4, 0.5, 0.18, 0.05)


func _act_banners() -> void:
	var colors := ["6a4ad6", "e8344e", "2f6bd8"]
	for k in 3:
		var color: String = colors[k]
		var banner := _prop("finale_banner_%s" % color, [
			PropKit.pt("8a5a2a", ShapeKit.cylinder(0.04, 0.05, 2.7, 8), Vector3(0.0, 1.35, 0.0)),
			PropKit.pt("ffcf3f", ShapeKit.sphere(0.09), Vector3(0.0, 2.75, 0.0)),
			PropKit.pt("8a5a2a", ShapeKit.cylinder(0.025, 0.025, 0.9, 6), Vector3(0.0, 2.55, 0.06), Vector3(0.0, 0.0, PI / 2.0)),
			PropKit.pt(color, ShapeKit.prism(PackedVector2Array([Vector2(-0.4, 0.0), Vector2(0.4, 0.0), Vector2(0.4, -1.3), Vector2(0.0, -1.6), Vector2(-0.4, -1.3)]), 0.03, 0.01), Vector3(0.0, 2.52, 0.08)),
			PropKit.pt("ffcf3f", ShapeKit.prism(InsigniaFactory.regular_polygon(4, 0.22), 0.03, 0.01), Vector3(0.0, 1.8, 0.11)),
			PropKit.pt("ffcf3f", ShapeKit.box(Vector3(0.8, 0.06, 0.02), 0.01, 0.005), Vector3(0.0, 1.32, 0.1), Vector3.ZERO, 0.0),
		])
		banner.position = _toward_middle(2.6) + Vector3(float(k - 1) * 3.2, 0.0, 0.0)
		_face(banner)
		banner.scale = Vector3(1.0, 0.01, 1.0)
		var t := _tween()
		t.tween_interval(0.1 + k * 0.15)
		t.tween_property(banner, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(banner, "rotation:z", 0.04, 0.5).set_trans(Tween.TRANS_SINE)
		t.tween_property(banner, "rotation:z", -0.04, 0.6).set_trans(Tween.TRANS_SINE)
		t.tween_property(banner, "rotation:z", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	_rain("sparkle", 30, [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")], 2.2, 0.14, false, -0.6)
	for piece: Piece3D in _pieces:
		_bow(piece, 0.6 + (piece.position.x + 4.0) * 0.03, 0.5, 0.25)
		_hop(piece, 1.75 + randf_range(0.0, 0.15), 0.38)


func _act_blossom() -> void:
	var p := _particles("petal", 150, 2.0, 0.24, [Color("ffffff"), Color("ffd1e1"), Color("ff9ec7"), Color("ff6f9f", 0.0)], _center + Vector3(0.0, 0.4, 0.0))
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 3.6
	p.emission_ring_inner_radius = 1.5
	p.emission_ring_height = 0.4
	p.direction = Vector3.UP
	p.spread = 20.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.2
	p.gravity = Vector3(0.0, 0.3, 0.0)
	p.tangential_accel_min = 5.0
	p.tangential_accel_max = 7.0
	p.radial_accel_min = -1.2
	p.radial_accel_max = -0.6
	p.angular_velocity_min = -300.0
	p.angular_velocity_max = 300.0
	p.emitting = true
	_after(2.0, func() -> void: p.emitting = false)
	_rain("petal", 30, [Color("ffe3ee"), Color("ffb3d1"), Color("ff8fb8")], 2.2, 0.18, false, -0.7)
	for piece: Piece3D in _pieces:
		_bow(piece, 0.3 + (piece.position.x + 4.0) * 0.05, 0.45, 0.3)
		_sway(piece, 1.4, 2, 0.5, 0.1, 0.06)


func _act_ninja() -> void:
	for piece: Piece3D in _pieces:
		var rig := piece.rig()
		var at := Vector3(piece.position.x, 0.4, piece.position.z)
		var gone := 0.15 + (piece.position.x + 4.0) * 0.07
		var t := _tween()
		t.tween_interval(gone)
		t.tween_callback(func() -> void:
			_burst("puff", at, 8, [Color("ffffff"), Color("c9c2dd", 0.8), Color("6e678c", 0.3)], 1.0, 0.6, 0.7, 0.3))
		t.tween_property(rig, "scale", Vector3.ONE * 0.01, 0.08)
		t.tween_interval(0.55)
		t.tween_callback(func() -> void:
			_burst("puff", at, 6, [Color("ffffff"), Color("c9c2dd", 0.8), Color("6e678c", 0.3)], 0.8, 0.6, 0.6, 0.26))
		t.tween_property(rig, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(rig, "rotation:y", TAU, 0.3).from(0.0)
	# Shuriken zipping across.
	for k in 4:
		_after(0.3 + k * 0.42, func() -> void:
			var star := _particles("star", 1, 0.7, 0.2, [Color("e9e4f5"), Color("6e678c")], _center + Vector3(-5.0 * (1.0 if k % 2 == 0 else -1.0), randf_range(0.6, 1.4), randf_range(-1.0, 1.0)))
			star.one_shot = true
			star.direction = Vector3(1.0 if k % 2 == 0 else -1.0, 0.0, 0.0)
			star.spread = 0.0
			star.initial_velocity_min = 14.0
			star.initial_velocity_max = 14.0
			star.angular_velocity_min = 900.0
			star.angular_velocity_max = 900.0
			star.emitting = true)


func _act_disco() -> void:
	var ball := _prop("finale_disco_ball", [
		PropKit.pt("e8ecff", ShapeKit.frustum(10, 0.48, 0.34, 0.24, 0.0), Vector3(0.0, 0.12, 0.0)),
		PropKit.pt("c9d0f0", ShapeKit.frustum(10, 0.34, 0.48, 0.24, PI / 10.0), Vector3(0.0, -0.12, 0.0)),
		PropKit.pt("e8ecff", ShapeKit.frustum(10, 0.34, 0.12, 0.16, PI / 10.0), Vector3(0.0, 0.32, 0.0)),
		PropKit.pt("c9d0f0", ShapeKit.frustum(10, 0.12, 0.34, 0.16, 0.0), Vector3(0.0, -0.32, 0.0)),
		PropKit.pt("c0c8d8", ShapeKit.cylinder(0.02, 0.02, 3.0, 6), Vector3(0.0, 1.9, 0.0), Vector3.ZERO, 0.0),
	])
	var top := _toward_middle(1.0) + Vector3(0.0, 2.3, 0.0)
	ball.position = top + Vector3(0.0, 3.0, 0.0)
	ball.scale = Vector3.ONE * 1.6
	var t := _tween()
	t.tween_property(ball, "position", top, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var spin := _tween()
	spin.tween_property(ball, "rotation:y", TAU * 2.0, DURATION).from(0.0)
	# Spots of coloured light thrown off the ball.
	var spots := FxTextures.particles("dot", true, _amount(70), 1.0, 0.28 * PARTICLE_SCALE)
	spots.local_coords = false
	spots.position = top
	spots.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	spots.emission_sphere_radius = 0.7
	spots.direction = Vector3(0.0, -0.4, 0.0)
	spots.spread = 180.0
	spots.initial_velocity_min = 2.5
	spots.initial_velocity_max = 4.0
	spots.gravity = Vector3.ZERO
	spots.color_ramp = FxTextures.gradient([Color.WHITE, Color(1, 1, 1, 0.8)])
	spots.color_initial_ramp = FxTextures.rainbow()
	spots.emitting = false
	add_child(spots)
	_after(0.45, func() -> void: spots.emitting = true)
	_after(2.2, func() -> void: spots.emitting = false)
	# Floor lights flash under the dancers.
	for k in 7:
		_after(0.5 + k * 0.28, func() -> void:
			var piece: Piece3D = _pieces[randi() % _pieces.size()]
			var floor_light := _burst("glow_ring", Vector3(piece.position.x, 0.05, piece.position.z), 1, [Color.WHITE, Color(PARTY[k % PARTY.size()], 0.3)], 0.0, 0.0, 0.4, 0.9)
			floor_light.color_initial_ramp = _palette([PARTY[k % PARTY.size()]]))
	for i in _pieces.size():
		var piece: Piece3D = _pieces[i]
		if i % 2 == 0:
			_sway(piece, 0.5, 6, 0.33, 0.2, 0.1)
		else:
			var rig := piece.rig()
			var d := _tween()
			d.tween_interval(0.5)
			for beat in 3:
				d.tween_property(rig, "rotation:y", PI * (1.0 if beat % 2 == 0 else 0.0), 0.33).set_trans(Tween.TRANS_BACK)
				d.parallel().tween_property(rig, "position:y", 0.2, 0.16).set_ease(Tween.EASE_OUT)
				d.parallel().tween_property(rig, "position:y", 0.0, 0.17).set_delay(0.16).set_ease(Tween.EASE_IN)
				d.tween_interval(0.3)
			d.tween_property(rig, "rotation:y", 0.0, 0.1)


func _act_tinikling() -> void:
	# Two bamboo poles lie across the front of the army and clap together in time.
	var mid := _toward_middle(1.25)
	var parts := [PropKit.pt("a8c850", ShapeKit.cylinder(0.075, 0.075, 9.2, 12), Vector3.ZERO, Vector3(0.0, 0.0, PI / 2.0))]
	for k in 11:
		parts.append(PropKit.pt("6b8a2a", ShapeKit.torus(0.065, 0.088, 12, 4), Vector3(-4.5 + k * 0.9, 0.0, 0.0), Vector3(0.0, 0.0, PI / 2.0), 0.0))
	var poles: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var pole := _prop("finale_bamboo_pole", parts)
		pole.position = mid + Vector3(0.0, 0.09, side * 0.38)
		poles.append(pole)
		_grow(pole, 0.0, 0.2)
	const BEAT := 0.36
	for k in 6:
		var clap := 0.25 + k * BEAT
		for p in 2:
			var pole := poles[p]
			var out := (mid.z + (-1.0 if p == 0 else 1.0) * 0.38)
			var shut := (mid.z + (-1.0 if p == 0 else 1.0) * 0.07)
			var t := _tween()
			t.tween_interval(clap)
			t.tween_property(pole, "position:z", shut, BEAT * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.tween_property(pole, "position:z", out, BEAT * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_after(clap + BEAT * 0.4, func() -> void:
			_burst("puff", mid + Vector3(randf_range(-3.0, 3.0), 0.1, 0.0), 5, [Color("f6e7c8"), Color("d9b98a", 0.4)], 0.8, 0.4, 0.5, 0.2))
		for i in _pieces.size():
			_hop(_pieces[i], clap + BEAT * 0.15 + (i % 2) * 0.02, 0.26, BEAT * 0.8)
	_rain("square", 60, [Color.WHITE, Color.WHITE], 2.2, 0.14, true, -1.0)


func _act_kaiju() -> void:
	var foot := _prop("finale_kaiju_foot", [
		PropKit.pt("4a8a3a", ShapeKit.box(Vector3(1.4, 0.6, 1.5), 0.3, 0.18), Vector3(0.0, 0.3, 0.0)),
		PropKit.pt("4a8a3a", ShapeKit.sphere(0.3), Vector3(-0.45, 0.24, 0.72)),
		PropKit.pt("4a8a3a", ShapeKit.sphere(0.32), Vector3(0.0, 0.26, 0.8)),
		PropKit.pt("4a8a3a", ShapeKit.sphere(0.3), Vector3(0.45, 0.24, 0.72)),
		PropKit.pt("fff6e0", ShapeKit.cone(0.1, 0.28, 8), Vector3(-0.47, 0.2, 1.0), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("fff6e0", ShapeKit.cone(0.11, 0.3, 8), Vector3(0.0, 0.22, 1.1), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("fff6e0", ShapeKit.cone(0.1, 0.28, 8), Vector3(0.47, 0.2, 1.0), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("4a8a3a", ShapeKit.cylinder(0.55, 0.62, 4.0, 16), Vector3(0.0, 2.5, -0.2)),
		PropKit.pt("2f6a2a", ShapeKit.torus(0.55, 0.66, 16, 6), Vector3(0.0, 1.2, -0.2), Vector3.ZERO, 0.0),
	])
	var at := _toward_middle(3.4)
	foot.position = at + Vector3(0.0, 7.0, 0.0)
	_face(foot)
	foot.scale = Vector3.ONE * 1.25
	var t := _tween()
	t.tween_interval(0.12)
	for stomp in 2:
		var land := 0.12 + stomp * 1.0
		t.tween_property(foot, "position:y", at.y, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_interval(0.3)
		t.tween_property(foot, "position:y", at.y + (3.5 if stomp == 0 else 8.0), 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_after(land + 0.24, func() -> void:
			var ring := _burst("glow_ring", at + Vector3(0.0, 0.1, 0.0), 2, [Color("fff6e0"), Color("c4a878", 0.3)], 0.0, 0.0, 0.7, 2.6)
			ring.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.2), Vector2(1.0, 2.0)])
			_burst("puff", at + Vector3(0.0, 0.2, 0.0), 26, [Color("f0e2c4"), Color("c4a878", 0.7), Color("8a6a3e", 0.3)], 3.0, 0.4, 1.0, 0.4, 80.0)
			for piece: Piece3D in _pieces:
				_hop(piece, randf_range(0.02, 0.1), 0.55, 0.42)
				_shake(piece, 0.45))
	_rain("puff", 10, [Color("f0e2c4", 0.6), Color("c4a878", 0.2)], 2.0, 0.3, false, -0.4)


func _act_treasure() -> void:
	var chest := _prop("finale_treasure_chest", [
		PropKit.pt("8a5a2a", ShapeKit.box(Vector3(0.9, 0.48, 0.6), 0.05, 0.02), Vector3(0.0, 0.24, 0.0)),
		PropKit.pt("ffcf3f", ShapeKit.box(Vector3(0.92, 0.06, 0.62), 0.02, 0.01), Vector3(0.0, 0.08, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("ffcf3f", ShapeKit.box(Vector3(0.92, 0.06, 0.62), 0.02, 0.01), Vector3(0.0, 0.42, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("ffcf3f", ShapeKit.box(Vector3(0.12, 0.16, 0.05), 0.02, 0.01), Vector3(0.0, 0.4, 0.31)),
		PropKit.pt("ffe58a|g0.8", ShapeKit.box(Vector3(0.82, 0.04, 0.52), 0.02, 0.01), Vector3(0.0, 0.47, 0.0), Vector3.ZERO, 0.0),
	])
	var lid := PropKit.model("finale_treasure_lid", [
		PropKit.pt("8a5a2a", ShapeKit.cylinder(0.3, 0.3, 0.9, 16), Vector3(0.0, 0.0, 0.3), Vector3(0.0, 0.0, PI / 2.0)),
		PropKit.pt("ffcf3f", ShapeKit.torus(0.28, 0.33, 16, 5), Vector3(0.38, 0.0, 0.3), Vector3(0.0, 0.0, PI / 2.0), 0.0),
		PropKit.pt("ffcf3f", ShapeKit.torus(0.28, 0.33, 16, 5), Vector3(-0.38, 0.0, 0.3), Vector3(0.0, 0.0, PI / 2.0), 0.0),
	])
	lid.position = Vector3(0.0, 0.48, -0.3)  # Hinged along the back edge.
	lid.scale = Vector3(1.0, 0.45, 1.0)
	chest.add_child(lid)
	var at := _toward_middle(1.3)
	chest.position = at - Vector3(0.0, 0.8, 0.0)
	_face(chest)
	chest.scale = Vector3.ONE * 1.8
	var t := _tween()
	t.tween_property(chest, "position:y", at.y, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.15)
	t.tween_property(lid, "rotation:x", -1.9, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var coins := _particles("coin", 70, 1.2, 0.2, [Color("fff1b0"), Color("ffcf3f"), Color("d4a017")], at + Vector3(0.0, 0.95, 0.0))
	coins.direction = Vector3(0.0, 1.0, 0.25 * _back)
	coins.spread = 28.0
	coins.initial_velocity_min = 3.0
	coins.initial_velocity_max = 4.6
	coins.gravity = Vector3(0.0, -6.0, 0.0)
	coins.angular_velocity_min = -400.0
	coins.angular_velocity_max = 400.0
	coins.emitting = false
	_after(0.6, func() -> void:
		coins.emitting = true
		_burst("glow_ring", at + Vector3(0.0, 0.8, 0.0), 1, [Color("ffffff"), Color("ffcf3f", 0.3)], 0.0, 0.0, 0.6, 2.2)
		_burst("sparkle", at + Vector3(0.0, 0.9, 0.0), 30, [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")], 3.0, -1.0, 1.0, 0.18))
	_after(1.9, func() -> void: coins.emitting = false)
	for i in _pieces.size():
		_hop(_pieces[i], 0.65 + i * 0.03, 0.45)
		_hop(_pieces[i], 1.5 + i * 0.03, 0.35)


func _act_neon() -> void:
	var sign_board := _prop("finale_neon_sign", [
		PropKit.pt("3a3350", ShapeKit.cylinder(0.05, 0.05, 1.5, 8), Vector3(-1.3, 0.75, -0.05)),
		PropKit.pt("3a3350", ShapeKit.cylinder(0.05, 0.05, 1.5, 8), Vector3(1.3, 0.75, -0.05)),
		PropKit.pt("1b1440", ShapeKit.box(Vector3(3.3, 1.0, 0.08), 0.12, 0.03), Vector3(0.0, 1.95, 0.0)),
		PropKit.pt("ff2bd6|g2.0", ShapeKit.box(Vector3(3.1, 0.05, 0.04), 0.02, 0.01), Vector3(0.0, 2.38, 0.05), Vector3.ZERO, 0.0),
		PropKit.pt("ff2bd6|g2.0", ShapeKit.box(Vector3(3.1, 0.05, 0.04), 0.02, 0.01), Vector3(0.0, 1.52, 0.05), Vector3.ZERO, 0.0),
		PropKit.pt("ff2bd6|g2.0", ShapeKit.box(Vector3(0.05, 0.9, 0.04), 0.02, 0.01), Vector3(-1.53, 1.95, 0.05), Vector3.ZERO, 0.0),
		PropKit.pt("ff2bd6|g2.0", ShapeKit.box(Vector3(0.05, 0.9, 0.04), 0.02, 0.01), Vector3(1.53, 1.95, 0.05), Vector3.ZERO, 0.0),
		PropKit.pt("3ad6ff|g2.0", ShapeKit.box(Vector3(2.4, 0.04, 0.04), 0.02, 0.01), Vector3(0.0, 1.66, 0.05), Vector3.ZERO, 0.0),
	])
	var word := _label("VICTORY!", Color("ff9ae6"), Color("ff2bd6"), 0.62)
	word.position = Vector3(0.0, 2.0, 0.07)
	sign_board.add_child(word)
	sign_board.position = _toward_middle(2.5)
	_face(sign_board)
	sign_board.scale = Vector3(1.0, 0.01, 1.0)
	var t := _tween()
	t.tween_property(sign_board, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# The tube sputters on.
	word.visible = false
	for blink: Array in [[true, 0.08], [false, 0.06], [true, 0.05], [false, 0.12], [true, 0.0]]:
		t.tween_callback(func() -> void: word.visible = blink[0])
		t.tween_interval(blink[1])
	t.tween_callback(func() -> void:
		_burst("square", sign_board.position + Vector3(0.0, 2.0, 0.2 * _back), 30, [Color("e8fbff"), Color("3ad6ff"), Color("ff2bd6", 0.3)], 3.0, -1.0, 0.8, 0.14))
	for i in _pieces.size():
		for beat in 4:
			_hop(_pieces[i], 0.7 + beat * 0.42 + (i % 2) * 0.21, 0.22, 0.3)
	_rain("streak", 30, [Color("ff2bd6"), Color("3ad6ff")], 2.2, 0.25, false, -2.2)


func _act_airship() -> void:
	var ship := _prop("finale_airship", [
		PropKit.pt("c8a060", ShapeKit.capsule(0.55, 2.6, 20), Vector3.ZERO, Vector3(0.0, 0.0, PI / 2.0)),
		PropKit.pt("e8c06a", ShapeKit.torus(0.52, 0.6, 24, 5), Vector3(0.6, 0.0, 0.0), Vector3(0.0, 0.0, PI / 2.0), 0.0),
		PropKit.pt("e8c06a", ShapeKit.torus(0.52, 0.6, 24, 5), Vector3(-0.6, 0.0, 0.0), Vector3(0.0, 0.0, PI / 2.0), 0.0),
		PropKit.pt("a8742a", ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(-0.5, 0.0), Vector2(-0.5, 0.5)]), 0.04, 0.012), Vector3(-1.05, 0.25, 0.0)),
		PropKit.pt("a8742a", ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(-0.5, 0.0), Vector2(-0.5, 0.5)]), 0.04, 0.012), Vector3(-1.05, -0.25, 0.0), Vector3(PI, 0.0, 0.0)),
		PropKit.pt("6b3e22", ShapeKit.box(Vector3(0.9, 0.26, 0.42), 0.06, 0.03), Vector3(0.0, -0.78, 0.0)),
		PropKit.pt("ffe58a|g0.8", ShapeKit.box(Vector3(0.7, 0.08, 0.44), 0.02, 0.01), Vector3(0.0, -0.74, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("3a3350", ShapeKit.cylinder(0.012, 0.012, 0.32, 4), Vector3(-0.35, -0.55, 0.0), Vector3(0.0, 0.0, 0.3), 0.0),
		PropKit.pt("3a3350", ShapeKit.cylinder(0.012, 0.012, 0.32, 4), Vector3(0.35, -0.55, 0.0), Vector3(0.0, 0.0, -0.3), 0.0),
	])
	var propeller := PropKit.model("finale_airship_prop", [
		PropKit.pt("c0c8d8", ShapeKit.box(Vector3(0.06, 0.5, 0.02), 0.02, 0.01), Vector3.ZERO),
		PropKit.pt("c0c8d8", ShapeKit.box(Vector3(0.06, 0.5, 0.02), 0.02, 0.01), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0)),
	])
	propeller.position = Vector3(-0.52, -0.78, 0.0)
	propeller.rotation.y = PI / 2.0
	ship.add_child(propeller)
	var spin := _tween()
	spin.tween_property(propeller, "rotation:z", TAU * 8.0, DURATION).from(0.0)
	var lane := _toward_middle(0.9).z
	_fly(ship, func(u: float) -> Vector3: return Vector3(lerpf(-6.5, 6.5, u), 2.7 + 0.12 * sin(u * TAU * 2.0), lane), 0.0, 2.5)
	var cogs := FxTextures.particles("gear", false, _amount(26), 1.4, 0.16 * PARTICLE_SCALE)
	cogs.local_coords = false
	cogs.position = Vector3(0.0, -0.9, 0.0)
	cogs.direction = Vector3.DOWN
	cogs.spread = 30.0
	cogs.initial_velocity_min = 0.5
	cogs.initial_velocity_max = 1.2
	cogs.gravity = Vector3(0.0, -2.0, 0.0)
	cogs.angular_velocity_min = -300.0
	cogs.angular_velocity_max = 300.0
	cogs.color_ramp = FxTextures.gradient([Color("fff1b0"), Color("e8c06a"), Color("a8742a")])
	cogs.emitting = true
	ship.add_child(cogs)
	_rain("streak", 40, [Color("e8344e"), Color("ffd23f"), Color("e8c06a")], 2.2, 0.28, false, -1.0)
	for piece: Piece3D in _pieces:
		var rig := piece.rig()
		var t := _tween()
		t.tween_interval(randf_range(0.2, 0.5))
		t.tween_property(rig, "rotation:x", 0.3, 0.3)  # Looking up at it.
		t.tween_interval(1.2)
		t.tween_property(rig, "rotation:x", 0.0, 0.3)


func _act_aurora() -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 3.4)
	p.mesh = q
	p.material_override = FxTextures.particle_material("beam", false)
	p.amount = _amount(40)
	p.lifetime = 1.6
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = _toward_middle(3.4) + Vector3(0.0, 2.6, 0.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(5.0, 0.3, 0.6)
	p.direction = Vector3(1.0, 0.0, 0.0)
	p.spread = 10.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.8
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.4), Vector2(0.5, 1.0), Vector2(1.0, 0.6)])
	p.color_ramp = FxTextures.gradient([Color("4dffb0", 0.0), Color("4dffb0", 0.85), Color("3ad6ff", 0.7), Color("b84dff", 0.5), Color("b84dff", 0.0)], false)
	p.emitting = true
	add_child(p)
	_after(2.1, func() -> void: p.emitting = false)
	_rain("snowflake", 44, [Color("ffffff"), Color("e6f6ff")], 2.2, 0.14, false, -0.6)
	_after(0.4, func() -> void:
		_burst("sparkle", _toward_middle(3.0) + Vector3(0.0, 3.0, 0.0), 30, [Color("ffffff"), Color("d6fff0")], 2.0, 0.0, 1.6, 0.14))
	for piece: Piece3D in _pieces:
		var rig := piece.rig()
		var t := _tween()
		t.tween_interval(randf_range(0.1, 0.4))
		t.tween_property(rig, "rotation:x", 0.3, 0.4).set_trans(Tween.TRANS_SINE)
		t.tween_interval(1.1)
		t.tween_property(rig, "rotation:x", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
		_sway(piece, 0.5, 3, 0.55, 0.08, 0.0)


func _act_thunder() -> void:
	for k in 6:
		_after(0.12 + k * 0.38, func() -> void:
			var at := _center + Vector3(lerpf(-3.6, 3.6, fmod(k * 0.37 + 0.1, 1.0)), 0.0, randf_range(-0.8, 0.8) - 1.6 * _back)
			_flash(at, Color("cfeeff"), 0.4, 0.9, 5.0)
			_burst("bolt", at + Vector3(0.0, 1.4, 0.0), 4, [Color.WHITE, Color("fffbd1"), Color("6fd3ff")], 0.5, 0.0, 0.35, 0.8)
			_burst("puff", at + Vector3(0.0, 0.2, 0.0), 10, [Color("ffffff"), Color("d9e8ff", 0.7), Color("8fa8d6", 0.3)], 1.8, 0.4, 0.7, 0.3, 80.0)
			for piece: Piece3D in _pieces:
				if absf(piece.position.x - at.x) < 1.3:
					_hop(piece, 0.02, 0.4, 0.34))
	_rain("rune", 26, [Color("e8f8ff"), Color("6fd3ff"), Color("3a5bff")], 2.2, 0.18, false, -0.5)


func _act_pyramid() -> void:
	var corner := sqrt(2.0)
	var parts := [
		PropKit.pt("ffcf3f", ShapeKit.frustum(4, 1.5 * corner, 0.14 * corner, 1.9, PI / 4.0), Vector3(0.0, 0.95, 0.0)),
		PropKit.pt("fff6c8|g1.4", ShapeKit.frustum(4, 0.14 * corner, 0.0, 0.24, PI / 4.0), Vector3(0.0, 2.02, 0.0)),
	]
	for y: float in [0.45, 0.95, 1.45]:
		var r := lerpf(1.5, 0.14, y / 1.9) + 0.012
		parts.append(PropKit.pt("e0a520", ShapeKit.frustum(4, r * corner, (r - 0.04) * corner, 0.05, PI / 4.0), Vector3(0.0, y, 0.0), Vector3.ZERO, 0.0))
	var pyramid := _prop("finale_golden_pyramid", parts)
	var at := _toward_middle(3.6)
	pyramid.position = at - Vector3(0.0, 2.3, 0.0)
	var t := _tween()
	t.tween_property(pyramid, "position:y", at.y, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_after(0.1, func() -> void:
		_burst("puff", at + Vector3(0.0, 0.2, 0.0), 24, [Color("fbe8b0"), Color("e8c06a", 0.6), Color("b88a3a", 0.2)], 2.4, 0.3, 1.0, 0.4, 85.0))
	var rays := _particles("sun", 1, 1.8, 2.4, [Color("fff6c8", 0.0), Color("ffe58a", 0.8), Color("ffcf3f", 0.0)], at + Vector3(0.0, 2.2, -0.3 * _back))
	rays.one_shot = true
	rays.gravity = Vector3.ZERO
	rays.initial_velocity_min = 0.0
	rays.initial_velocity_max = 0.0
	rays.angular_velocity_min = 25.0
	rays.angular_velocity_max = 25.0
	rays.emitting = false
	_after(0.7, func() -> void: rays.emitting = true)
	_rain("sparkle", 36, [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")], 2.2, 0.14, false, -0.6)
	for piece: Piece3D in _pieces:
		_bow(piece, 0.9 + (piece.position.x + 4.0) * 0.03, 0.6, 0.3)


func _act_breakdance() -> void:
	for i in _pieces.size():
		var piece: Piece3D = _pieces[i]
		var rig := piece.rig()
		if i % 4 == 1:
			# A head spin: up, over onto its head, spin, and back on its feet.
			var t := _tween()
			t.tween_interval(0.2 + (i % 3) * 0.1)
			t.tween_property(rig, "position:y", 0.5, 0.15).set_ease(Tween.EASE_OUT)
			t.tween_property(rig, "rotation:x", PI, 0.15)
			t.parallel().tween_property(rig, "position:y", 0.68, 0.15)
			t.tween_property(rig, "rotation:y", TAU * 4.0, 1.2).from(0.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			t.tween_property(rig, "rotation:x", 0.0, 0.15)
			t.parallel().tween_property(rig, "position:y", 0.3, 0.15)
			t.tween_property(rig, "position:y", 0.0, 0.12).set_ease(Tween.EASE_IN)
		else:
			# Toprock: side steps with a lean on the beat.
			var t := _tween()
			t.tween_interval(randf_range(0.0, 0.15))
			for beat in 6:
				var dir := 1.0 if beat % 2 == 0 else -1.0
				t.tween_property(rig, "rotation:z", 0.2 * dir, 0.17).set_trans(Tween.TRANS_BACK)
				t.parallel().tween_property(rig, "position:x", 0.1 * dir, 0.17)
				t.parallel().tween_property(rig, "position:y", 0.12, 0.09).set_ease(Tween.EASE_OUT)
				t.tween_property(rig, "position:y", 0.0, 0.17).set_ease(Tween.EASE_IN)
			t.tween_property(rig, "rotation:z", 0.0, 0.15)
			t.parallel().tween_property(rig, "position:x", 0.0, 0.15)
	for k in 6:
		_after(0.25 + k * 0.32, func() -> void:
			var spray := _burst("puff", _center + Vector3(randf_range(-3.5, 3.5), randf_range(0.8, 1.6), randf_range(-1.0, 1.0)), 12,
				[Color.WHITE, Color(1, 1, 1, 0.5)], 1.6, 0.0, 0.9, 0.34, 180.0)
			spray.color_initial_ramp = _palette([Color("ee5a1a"), Color("3ad6ff"), Color("ffd23f"), Color("ff2bd6"), Color("27c98f")]))
	_rain("note", 22, [Color("ffffff"), Color("ffd23f"), Color("ee5a1a")], 2.2, 0.26, false, 0.5)


func _act_pinata() -> void:
	var colors := ["ff5a5f", "ffd23f", "3d8bff", "27c98f", "b84dff"]
	var parts := [
		PropKit.pt("c8a060", ShapeKit.cylinder(0.012, 0.012, 2.0, 4), Vector3(0.0, 1.0, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("ff8ac0", ShapeKit.sphere(0.42), Vector3(0.0, -0.45, 0.0)),
	]
	for k in 5:
		var a := PI / 2.0 + TAU * k / 5.0
		var dir := Vector3(cos(a), sin(a), 0.0)
		parts.append(PropKit.pt(colors[k], ShapeKit.cone(0.16, 0.42, 12), Vector3(0.0, -0.45, 0.0) + dir * 0.5, Vector3(0.0, 0.0, a - PI / 2.0)))
		parts.append(PropKit.pt("fff6e0", ShapeKit.box(Vector3(0.04, 0.22, 0.01), 0.01, 0.004), Vector3(0.0, -0.45, 0.0) + dir * 0.78, Vector3(0.0, 0.0, a - PI / 2.0), 0.0))
	var pinata := _prop("finale_pinata", parts)
	var rest := _toward_middle(1.0) + Vector3(0.0, 2.3, 0.0)
	pinata.position = rest + Vector3(0.0, 2.0, 0.0)
	pinata.scale = Vector3.ONE * 1.6
	_face(pinata)
	var t := _tween()
	t.tween_property(pinata, "position", rest, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Two whacks: it swings and shudders.
	for whack in 2:
		t.tween_property(pinata, "rotation:z", 0.35 * (1.0 if whack == 0 else -1.0), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(pinata, "rotation:z", 0.0, 0.33).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.tween_property(pinata, "scale", Vector3.ONE * 1.9, 0.08)
	t.tween_property(pinata, "scale", Vector3.ONE * 0.01, 0.06)
	var hitter: Piece3D = _pieces[_pieces.size() / 2]
	_hop(hitter, 0.25, 0.9, 0.4)
	_hop(hitter, 0.7, 0.9, 0.4)
	for k in 2:
		_after(0.45 + k * 0.45, func() -> void:
			_burst("square", rest + Vector3(0.0, -0.7, 0.0), 10, [Color.WHITE], 1.4, -3.0, 0.6, 0.12, 120.0, true))
	_after(1.32, func() -> void:
		var candy := rest + Vector3(0.0, -0.7, 0.0)
		_burst("candy_cane", candy, 18, [Color.WHITE, Color.WHITE], 4.0, -5.0, 1.2, 0.22, 140.0)
		_burst("square", candy, 50, [Color.WHITE], 4.0, -5.0, 1.2, 0.14, 160.0, true)
		_burst("star", candy, 20, [Color("ffffff"), Color("ffe14d")], 3.4, -3.0, 1.0, 0.2, 160.0)
		_burst("coin", candy, 14, [Color("fff1b0"), Color("ffcf3f")], 3.6, -5.0, 1.1, 0.18, 140.0)
		for piece: Piece3D in _pieces:
			_hop(piece, randf_range(0.05, 0.2), 0.45))


func _act_volcano() -> void:
	var volcano := _prop("finale_volcano", [
		PropKit.pt("5a3a3a", ShapeKit.frustum(9, 1.7, 0.55, 1.6, 0.0), Vector3(0.0, 0.8, 0.0)),
		PropKit.pt("3a2a2a", ShapeKit.frustum(9, 1.75, 1.6, 0.25, 0.35), Vector3(0.0, 0.12, 0.0)),
		PropKit.pt("ff7a1a|g1.6", ShapeKit.cylinder(0.5, 0.5, 0.06, 16), Vector3(0.0, 1.6, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("ff7a1a|g1.4", ShapeKit.box(Vector3(0.14, 0.9, 0.05), 0.04, 0.01), Vector3(0.25, 1.15, 0.9), Vector3(-0.6, 0.0, -0.15), 0.0),
		PropKit.pt("ff7a1a|g1.4", ShapeKit.box(Vector3(0.12, 0.7, 0.05), 0.04, 0.01), Vector3(-0.45, 1.05, 0.85), Vector3(-0.6, 0.0, 0.25), 0.0),
	])
	var at := _toward_middle(3.8)
	volcano.position = at - Vector3(0.0, 1.8, 0.0)
	_face(volcano)
	var t := _tween()
	t.tween_property(volcano, "position:y", at.y, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var top := at + Vector3(0.0, 1.7, 0.0)
	var fire := _particles("flame", 50, 0.9, 0.42, [Color("fff3a8"), Color("ff8a1f"), Color("e8341c", 0.0)], top)
	fire.direction = Vector3.UP
	fire.spread = 18.0
	fire.initial_velocity_min = 3.0
	fire.initial_velocity_max = 5.0
	fire.gravity = Vector3(0.0, -2.0, 0.0)
	fire.emitting = false
	_after(0.7, func() -> void:
		fire.emitting = true
		_burst("puff", top, 20, [Color("8a7a7a"), Color("4a3a3a", 0.6), Color("2a1a1a", 0.2)], 2.0, 1.0, 1.4, 0.5, 60.0))
	_after(2.0, func() -> void: fire.emitting = false)
	# Glowing lava blobs flung out over the board.
	for k in 7:
		var blob := _prop("finale_lava_blob", [PropKit.pt("ff7a1a|g1.6", ShapeKit.sphere(0.13), Vector3.ZERO, Vector3.ZERO, 0.015)])
		blob.position = top
		var land := _center + Vector3(lerpf(-3.6, 3.6, k / 6.0), 0.1, randf_range(-1.2, 0.6))
		var peak := randf_range(1.6, 2.6)
		var delay := 0.75 + k * 0.12
		blob.scale = Vector3.ONE * 0.01
		_grow(blob, delay, 0.08)
		_fly(blob, func(u: float) -> Vector3: return top.lerp(land, u) + Vector3(0.0, peak * 4.0 * u * (1.0 - u), 0.0), delay, 0.6)
		_after(delay + 0.6, func() -> void:
			if is_instance_valid(blob):
				blob.visible = false
			_burst("flame", land, 8, [Color("fff3a8"), Color("ff8a1f"), Color("e8341c", 0.0)], 1.4, 1.5, 0.6, 0.24))
	_rain("sparkle", 30, [Color("fff3a8"), Color("ff8a1f"), Color("e8341c")], 2.2, 0.12, false, -0.4)
	for i in _pieces.size():
		_hop(_pieces[i], 0.8 + i * 0.03, 0.4)
		_hop(_pieces[i], 1.6 + i * 0.03, 0.3)


func _act_aura() -> void:
	var p := _particles("flame", 140, 0.6, 0.3, [Color("fff6c8"), Color("ffd23f"), Color("ff8a1f", 0.0)], _center)
	p.material_override = FxTextures.particle_material("flame", true)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	p.emission_points = _army_points(0.2)
	p.direction = Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.2
	p.gravity = Vector3(0.0, 1.0, 0.0)
	p.emitting = false
	_after(0.2, func() -> void: p.emitting = true)
	_after(2.0, func() -> void: p.emitting = false)
	_after(1.0, func() -> void:
		_flash(_center, Color("fff1b0"), 1.0, 2.2, 7.0)
		var ring := _burst("glow_ring", _center + Vector3(0.0, 0.1, 0.0), 2, [Color("ffffff"), Color("ffd23f", 0.3)], 0.0, 0.0, 0.8, 3.0)
		ring.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.2), Vector2(1.0, 2.6)])
		_burst("sparkle", _center + Vector3(0.0, 1.5, 0.0), 40, [Color("ffffff"), Color("ffe58a"), Color("ff8a1f")], 4.0, -0.5, 1.0, 0.2))
	for piece: Piece3D in _pieces:
		var rig := piece.rig()
		var t := _tween()
		t.tween_interval(randf_range(0.1, 0.3))
		t.tween_method(func(u: float) -> void:
			rig.position = Vector3(0.03 * sin(u * 90.0) * (1.0 - u), 0.3 * sin(minf(u * 1.6, 1.0) * PI * 0.5), 0.0)
			rig.scale = Vector3.ONE * (1.0 + 0.05 * sin(u * 40.0)), 0.0, 1.0, 1.4)
		t.tween_property(rig, "position", Vector3.ZERO, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(rig, "scale", Vector3.ONE, 0.3)


func _act_whale() -> void:
	var whale := _prop("finale_whale", [
		PropKit.pt("3d6bd6", ShapeKit.capsule(0.62, 3.0, 20), Vector3.ZERO, Vector3(0.0, 0.0, PI / 2.0)),
		PropKit.pt("dfe8ff", ShapeKit.capsule(0.5, 2.4, 16), Vector3(0.15, -0.2, 0.0), Vector3(0.0, 0.0, PI / 2.0)),
		PropKit.pt("3d6bd6", ShapeKit.cone(0.32, 0.9, 12), Vector3(-1.85, 0.05, 0.0), Vector3(0.0, 0.0, PI / 2.0)),
		PropKit.pt("3d6bd6", ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(-0.45, 0.55), Vector2(-0.6, 0.4), Vector2(-0.25, 0.0), Vector2(-0.6, -0.4), Vector2(-0.45, -0.55)]), 0.06, 0.02),
			Vector3(-2.2, 0.05, 0.0), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("3d6bd6", ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(-0.4, -0.15), Vector2(-0.25, 0.08)]), 0.04, 0.012), Vector3(0.6, -0.35, 0.55), Vector3(0.6, 0.4, -0.5)),
		PropKit.pt("3d6bd6", ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(-0.4, -0.15), Vector2(-0.25, 0.08)]), 0.04, 0.012), Vector3(0.6, -0.35, -0.55), Vector3(-0.6, -0.4, -0.5)),
		PropKit.pt("1d1736", ShapeKit.sphere(0.07), Vector3(1.05, 0.12, 0.5), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.07), Vector3(1.05, 0.12, -0.5), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.box(Vector3(0.7, 0.025, 1.05), 0.01, 0.005), Vector3(1.3, -0.12, 0.0), Vector3(0.0, 0.0, -0.25), 0.0),
	])
	var lane := _toward_middle(3.0).z
	whale.scale = Vector3.ONE * 1.1
	var path := func(u: float) -> Vector3:
		return Vector3(lerpf(-3.6, 3.6, u), -2.6 + 5.8 * sin(u * PI), lane)
	_fly(whale, path, 0.0, 2.3)
	var pitch := _tween()
	pitch.tween_property(whale, "rotation:z", -1.0, 2.3).from(1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var splash := func(x: float) -> void:
		var at := Vector3(x, 0.1, lane)
		_burst("bubble", at, 30, [Color("ffffff"), Color("c8f2ff"), Color("6fb8ff", 0.4)], 4.0, -5.0, 1.2, 0.24, 60.0)
		_burst("puff", at, 16, [Color("ffffff"), Color("e8f8ff", 0.7)], 2.4, -1.0, 0.9, 0.42, 80.0)
		var ring := _burst("ring", at, 2, [Color("ffffff"), Color("c8f2ff", 0.2)], 0.0, 0.0, 0.8, 2.0)
		ring.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.2), Vector2(1.0, 2.2)])
		for piece: Piece3D in _pieces:
			_hop(piece, randf_range(0.02, 0.12), 0.35, 0.34)
	_after(0.18, func() -> void: splash.call(-2.9))
	_after(1.95, func() -> void: splash.call(2.9))
	# A spout at the top of the leap.
	_after(1.0, func() -> void:
		var spout := _burst("bubble", whale.position + Vector3(0.2, 0.8, 0.0), 26, [Color("ffffff"), Color("c8f2ff"), Color("6fb8ff", 0.0)], 3.2, -3.0, 1.0, 0.16, 18.0)
		spout.direction = Vector3.UP)
	_rain("bubble", 30, [Color("ffffff"), Color("c8f2ff")], 2.2, 0.12, false, -1.4)


func _act_coronation() -> void:
	var parts := [
		PropKit.pt("ffcf3f", ShapeKit.lathe(PackedVector2Array([Vector2(0.9, 0.0), Vector2(0.95, 0.42), Vector2(0.95, 0.42), Vector2(0.85, 0.42), Vector2(0.82, 0.05)]), 40), Vector3.ZERO),
		PropKit.pt("e0a520", ShapeKit.torus(0.88, 1.0, 40, 6), Vector3(0.0, 0.04, 0.0), Vector3.ZERO, 0.02),
		PropKit.pt("8a1c3a", ShapeKit.sphere(0.8, 0.5, 24), Vector3(0.0, 0.3, 0.0), Vector3.ZERO, 0.0),
	]
	var point := ShapeKit.prism(PackedVector2Array([Vector2(-0.24, 0.0), Vector2(0.24, 0.0), Vector2(0.0, 0.5)]), 0.06, 0.02)
	for i in 6:
		var a := TAU * i / 6.0
		var out := Vector3(cos(a), 0.0, sin(a))
		var facing := Basis(Vector3.UP, PI / 2.0 - a) * Basis(Vector3.RIGHT, 0.12)
		parts.append(PropKit.pt("ffcf3f", point, out * 0.9 + Vector3(0.0, 0.4, 0.0), facing.get_euler()))
		parts.append(PropKit.pt("fff1b0", ShapeKit.sphere(0.07), out * 0.95 + Vector3(0.0, 0.92, 0.0)))
		var gem := Vector3(cos(a + TAU / 12.0), 0.0, sin(a + TAU / 12.0))
		parts.append(PropKit.pt("e8344e|g0.4" if i % 2 == 0 else "3d8bff|g0.4", ShapeKit.sphere(0.09, 0.1, 12), gem * 0.95 + Vector3(0.0, 0.22, 0.0)))
	parts.append(PropKit.pt("ffcf3f", ShapeKit.sphere(0.12), Vector3(0.0, 0.85, 0.0)))
	var crown := _prop("finale_coronation_crown", parts)
	var rest := _center + Vector3(0.0, 2.0, -0.4 * _back)
	var tilt := Node3D.new()  # Tipped toward the winner; the crown spins inside it.
	tilt.rotation.x = 0.35 * _back
	tilt.position = rest + Vector3(0.0, 4.0, 0.0)
	add_child(tilt)
	remove_child(crown)
	tilt.add_child(crown)
	var t := _tween()
	t.tween_property(tilt, "position", rest, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var spin := _tween()
	spin.tween_property(crown, "rotation:y", TAU * 0.75, DURATION).from(0.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_after(0.9, func() -> void:
		_burst("glow_ring", rest, 2, [Color("ffffff"), Color("ffcf3f", 0.3)], 0.0, 0.0, 0.8, 3.2)
		_burst("sparkle", rest, 50, [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")], 3.6, -1.0, 1.2, 0.2)
		_burst("star", rest, 20, [Color("ffffff"), Color("ffcf3f")], 2.8, -1.4, 1.1, 0.22))
	_rain("coin", 40, [Color("fff1b0"), Color("ffcf3f"), Color("d4a017")], 2.2, 0.18, false, -1.8)
	_rain("sparkle", 30, [Color("ffffff"), Color("ffe58a")], 2.2, 0.12, false, -0.6)
	for piece: Piece3D in _pieces:
		_bow(piece, 0.95 + (piece.position.x + 4.0) * 0.04, 0.55, 0.15)


func _act_snowman() -> void:
	var at := _toward_middle(1.3)
	var bottom := _prop("finale_snowman_bottom", [PropKit.pt("ffffff", ShapeKit.sphere(0.5, -1.0, 24), Vector3.ZERO)])
	var middle := _prop("finale_snowman_middle", [
		PropKit.pt("ffffff", ShapeKit.sphere(0.37, -1.0, 24), Vector3.ZERO),
		PropKit.pt("e63946", ShapeKit.torus(0.26, 0.36, 24, 8), Vector3(0.0, 0.3, 0.0), Vector3(0.15, 0.0, 0.0)),
		PropKit.pt("e63946", ShapeKit.box(Vector3(0.1, 0.32, 0.04), 0.03, 0.01), Vector3(0.22, 0.16, 0.24), Vector3(0.0, 0.0, 0.25)),
		PropKit.pt("1d1736", ShapeKit.sphere(0.05), Vector3(0.0, 0.08, 0.36), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.05), Vector3(0.0, -0.1, 0.36), Vector3.ZERO, 0.0),
		PropKit.pt("6b3e22", ShapeKit.cylinder(0.025, 0.02, 0.7, 6), Vector3(0.55, 0.15, 0.0), Vector3(0.0, 0.0, -1.0)),
		PropKit.pt("6b3e22", ShapeKit.cylinder(0.025, 0.02, 0.7, 6), Vector3(-0.55, 0.15, 0.0), Vector3(0.0, 0.0, 1.0)),
	])
	var head := _prop("finale_snowman_head", [
		PropKit.pt("ffffff", ShapeKit.sphere(0.27, -1.0, 24), Vector3.ZERO),
		PropKit.pt("ff8a1f", ShapeKit.cone(0.05, 0.24, 8), Vector3(0.0, 0.0, 0.36), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("1d1736", ShapeKit.sphere(0.04), Vector3(-0.09, 0.08, 0.24), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.04), Vector3(0.09, 0.08, 0.24), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.cylinder(0.28, 0.28, 0.04, 20), Vector3(0.0, 0.24, 0.0)),
		PropKit.pt("1d1736", ShapeKit.cylinder(0.18, 0.19, 0.3, 20), Vector3(0.0, 0.4, 0.0)),
		PropKit.pt("e63946", ShapeKit.cylinder(0.191, 0.195, 0.06, 20), Vector3(0.0, 0.29, 0.0), Vector3.ZERO, 0.0),
	])
	var stack := [[bottom, 0.45, 0.1], [middle, 1.12, 0.55], [head, 1.66, 1.0]]
	for entry: Array in stack:
		var ball: Node3D = entry[0]
		var y: float = entry[1]
		var delay: float = entry[2]
		ball.position = at + Vector3(0.0, y + 4.0, 0.0)
		_face(ball)
		var t := _tween()
		t.tween_interval(delay)
		t.tween_property(ball, "position:y", at.y + y, 0.32).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_after(delay + 0.12, func() -> void:
			_burst("snowflake", at + Vector3(0.0, y - 0.3, 0.0), 14, [Color("ffffff"), Color("e6f6ff")], 2.2, -1.0, 0.8, 0.16, 120.0)
			for piece: Piece3D in _pieces:
				if absf(piece.position.x) < 2.5:
					_hop(piece, 0.0, 0.3, 0.3))
	_rain("snowflake", 50, [Color("ffffff"), Color("e6f6ff")], 2.3, 0.15, false, -0.7)
	_after(1.6, func() -> void:
		_burst("sparkle", at + Vector3(0.0, 1.8, 0.0), 26, [Color("ffffff"), Color("ffe58a"), Color("e63946")], 2.4, -0.8, 1.0, 0.18))


func _act_pumpkins() -> void:
	for i in 10:
		var pumpkin := _prop("finale_jack_o_lantern", _pumpkin_parts())
		var x := lerpf(-4.0, 4.0, (i % 5) / 4.0) + (0.5 if i < 5 else -0.5)
		pumpkin.position = _center + Vector3(x, 0.0, (0.5 if i < 5 else -1.5) * _back)
		_face(pumpkin)
		pumpkin.rotation.y += randf_range(-0.4, 0.4)
		_grow(pumpkin, 0.15 + i * 0.12, 0.3, Vector3.ONE * randf_range(1.3, 1.6))
	var bats := _particles("bat", 20, 1.6, 0.26, [Color("4a2a6e"), Color("2b1740")], _center + Vector3(0.0, 0.8, 0.0))
	bats.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bats.emission_box_extents = Vector3(3.5, 0.3, 1.5)
	bats.direction = Vector3.UP
	bats.spread = 60.0
	bats.initial_velocity_min = 1.0
	bats.initial_velocity_max = 2.0
	bats.gravity = Vector3(0.0, 0.5, 0.0)
	bats.emitting = false
	_after(0.8, func() -> void: bats.emitting = true)
	_after(2.0, func() -> void: bats.emitting = false)
	for i in _pieces.size():
		_sway(_pieces[i], 0.2 + i * 0.03, 4, 0.5, 0.18, 0.1)


func _pumpkin_parts() -> Array:
	var parts := [PropKit.pt("ff8a1f", ShapeKit.sphere(0.26, 0.38, 20), Vector3(0.0, 0.22, 0.0), Vector3.ZERO, 0.0)]
	for k in 6:
		var a := TAU * k / 6.0
		parts.append(PropKit.pt("ff8a1f", ShapeKit.sphere(0.16, 0.4, 14), Vector3(cos(a) * 0.15, 0.22, sin(a) * 0.15)))
	parts.append(PropKit.pt("4a6b2a", ShapeKit.cylinder(0.03, 0.045, 0.14, 8), Vector3(0.02, 0.46, 0.0), Vector3(0.0, 0.0, -0.3), 0.012))
	var eye := ShapeKit.prism(PackedVector2Array([Vector2(-0.05, -0.03), Vector2(0.05, -0.03), Vector2(0.0, 0.05)]), 0.02, 0.006)
	parts.append(PropKit.pt("ffcf3f|g1.6", eye, Vector3(-0.09, 0.28, 0.29), Vector3.ZERO, 0.0))
	parts.append(PropKit.pt("ffcf3f|g1.6", eye, Vector3(0.09, 0.28, 0.29), Vector3.ZERO, 0.0))
	parts.append(PropKit.pt("ffcf3f|g1.6", ShapeKit.prism(PackedVector2Array([Vector2(-0.12, 0.02), Vector2(-0.06, -0.04), Vector2(0.0, 0.0), Vector2(0.06, -0.04), Vector2(0.12, 0.02), Vector2(0.0, -0.08)]), 0.02, 0.006),
		Vector3(0.0, 0.15, 0.3), Vector3.ZERO, 0.0))
	return parts


func _act_envelopes() -> void:
	for i in 12:
		var envelope := _prop("finale_red_envelope", [
			PropKit.pt("d62828", ShapeKit.box(Vector3(0.3, 0.42, 0.03), 0.02, 0.01), Vector3.ZERO),
			PropKit.pt("ffcf3f", ShapeKit.prism(PackedVector2Array([Vector2(-0.15, 0.21), Vector2(0.15, 0.21), Vector2(0.0, 0.08)]), 0.01, 0.003), Vector3(0.0, 0.0, 0.02), Vector3.ZERO, 0.0),
			PropKit.pt("ffcf3f", ShapeKit.cylinder(0.04, 0.04, 0.01, 12), Vector3(0.0, 0.08, 0.026), Vector3(PI / 2.0, 0.0, 0.0), 0.0),
		])
		var from := _center + Vector3(randf_range(-4.0, 4.0), randf_range(3.6, 4.6), randf_range(-1.5, 1.2))
		var to := Vector3(from.x + randf_range(-0.6, 0.6), randf_range(0.3, 0.9), from.z)
		var delay := randf_range(0.0, 0.7)
		envelope.position = from
		_fly(envelope, func(u: float) -> Vector3: return from.lerp(to, u) + Vector3(0.35 * sin(u * TAU * 1.5), 0.0, 0.0), delay, 1.6)
		var t := _tween()
		t.tween_interval(delay)
		t.tween_method(func(u: float) -> void:
			envelope.rotation = Vector3(0.5 * sin(u * TAU * 2.0), u * TAU * 1.5, 0.4 * cos(u * TAU * 1.5)), 0.0, 1.0, 1.6)
	for k in 4:
		_after(0.5 + k * 0.4, func() -> void:
			_burst("coin", _center + Vector3(randf_range(-3.0, 3.0), 0.8, randf_range(-1.0, 1.0)), 12, [Color("fff1b0"), Color("ffcf3f")], 2.8, -5.0, 0.9, 0.18, 60.0)
			_burst("sparkle", _center + Vector3(randf_range(-3.0, 3.0), 1.0, randf_range(-1.0, 1.0)), 14, [Color("ffffff"), Color("ffcf3f"), Color("d62828")], 2.4, -2.0, 0.6, 0.14))
	for i in _pieces.size():
		_hop(_pieces[i], 0.4 + i * 0.04, 0.4)
		_hop(_pieces[i], 1.4 + i * 0.03, 0.3)


func _act_sunstars() -> void:
	var parts := [PropKit.pt("ffcf3f|g0.8", ShapeKit.cylinder(0.62, 0.62, 0.08, 32), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0))]
	var ray := ShapeKit.prism(PackedVector2Array([Vector2(-0.12, 0.0), Vector2(0.12, 0.0), Vector2(0.0, 0.5)]), 0.06, 0.02)
	var small := ShapeKit.prism(PackedVector2Array([Vector2(-0.05, 0.0), Vector2(0.05, 0.0), Vector2(0.0, 0.3)]), 0.05, 0.015)
	for i in 8:
		var a := TAU * i / 8.0
		for k: float in [-1.0, 0.0, 1.0]:
			var b := a + k * 0.16
			parts.append(PropKit.pt("ffcf3f|g0.8", ray if k == 0.0 else small, Vector3(sin(b), cos(b), 0.0) * 0.64, Vector3(0.0, 0.0, -b)))
	var sun := _prop("finale_kalayaan_sun", parts)
	var rest := _toward_middle(3.6) + Vector3(0.0, 2.1, 0.0)
	sun.position = rest - Vector3(0.0, 2.5, 0.0)
	_face(sun)
	var t := _tween()
	t.tween_property(sun, "position", rest, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var turn := _tween()
	turn.tween_method(func(u: float) -> void:
		sun.rotation.z = u * PI * 0.5, 0.0, 1.0, DURATION)
	for k in 3:
		var star := _prop("finale_kalayaan_star", [PropKit.pt("ffcf3f|g0.6", ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.32, 0.13), 0.06, 0.02), Vector3.ZERO)])
		var a := PI / 2.0 + TAU * k / 3.0
		star.position = rest + Vector3(cos(a) * 1.7 * _back, sin(a) * 1.1, 0.2 * _back)
		_face(star)
		_grow(star, 0.8 + k * 0.2, 0.25)
	var confetti := _rain("square", 70, [Color.WHITE, Color.WHITE], 2.2, 0.14, false, -1.2)
	confetti.color_initial_ramp = _palette([Color("0038a8"), Color("ce1126"), Color("ffcf3f"), Color("ffffff")])
	for piece: Piece3D in _pieces:
		var rig := piece.rig()
		var s := _tween()
		s.tween_interval(0.6)
		s.tween_property(rig, "rotation:x", 0.18, 0.15)  # Salute.
		s.tween_interval(0.7)
		s.tween_property(rig, "rotation:x", 0.0, 0.15)
		_hop(piece, 1.7 + randf_range(0.0, 0.2), 0.42)


func _act_autumn() -> void:
	var gust := _particles("leaf", 110, 1.6, 0.28, [Color.WHITE, Color.WHITE], _center + Vector3(-5.5 * _back, 1.0, 0.0))
	gust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	gust.emission_box_extents = Vector3(0.3, 1.0, 2.0)
	gust.direction = Vector3(_back, 0.2, 0.0)
	gust.spread = 20.0
	gust.initial_velocity_min = 4.0
	gust.initial_velocity_max = 7.0
	gust.gravity = Vector3(0.0, -0.8, 0.0)
	gust.angular_velocity_min = -400.0
	gust.angular_velocity_max = 400.0
	gust.color_initial_ramp = _palette([Color("ff8a1f"), Color("c8401c"), Color("ffcf3f"), Color("8a4a1e")])
	gust.color_ramp = FxTextures.gradient([Color.WHITE, Color.WHITE])
	gust.emitting = true
	_after(1.9, func() -> void: gust.emitting = false)
	for piece: Piece3D in _pieces:
		var land := 0.5 + (piece.position.x + 4.0) * 0.08
		_hop(piece, land - 0.4, 0.5, 0.42)
		_after(land, func() -> void:
			var pile := _burst("leaf", Vector3(piece.position.x, 0.2, piece.position.z), 8, [Color.WHITE, Color.WHITE], 1.6, -2.5, 0.8, 0.16, 70.0)
			pile.color_initial_ramp = _palette([Color("ff8a1f"), Color("c8401c"), Color("ffcf3f")]))


func _act_beach() -> void:
	for k in 4:
		var ball := _prop("finale_beach_ball", [
			PropKit.pt("ffffff", ShapeKit.sphere(0.42, -1.0, 24), Vector3.ZERO),
			PropKit.pt("ff5a5f", ShapeKit.torus(0.34, 0.44, 28, 6), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0), 0.0),
			PropKit.pt("3d8bff", ShapeKit.torus(0.34, 0.44, 28, 6), Vector3.ZERO, Vector3(PI / 2.0, PI / 2.0, 0.0), 0.0),
			PropKit.pt("ffd23f", ShapeKit.torus(0.34, 0.44, 28, 6), Vector3.ZERO, Vector3.ZERO, 0.0),
		])
		var dir := 1.0 if k % 2 == 0 else -1.0
		var lane := _center.z + lerpf(-1.4, 1.4, k / 3.0) * _back
		var delay := k * 0.15
		ball.position = Vector3(-5.5 * dir, 0.3, lane)
		_fly(ball, func(u: float) -> Vector3: return Vector3(lerpf(-5.5, 5.5, u) * dir, 0.42 + 1.1 * absf(sin(u * PI * 3.0)), lane), delay, 2.3 - delay)
		var roll := _tween()
		roll.tween_interval(delay)
		roll.tween_property(ball, "rotation", Vector3(TAU * 2.0, TAU, -TAU * 3.0 * dir), 2.3 - delay)
	var sun := _particles("sun", 1, 2.2, 2.0, [Color("fff6c8", 0.0), Color("ffe58a", 0.7), Color("ffcf3f", 0.0)], _toward_middle(4.0) + Vector3(0.0, 3.0, 0.0))
	sun.one_shot = true
	sun.gravity = Vector3.ZERO
	sun.initial_velocity_min = 0.0
	sun.initial_velocity_max = 0.0
	sun.angular_velocity_min = 20.0
	sun.angular_velocity_max = 20.0
	sun.emitting = true
	_rain("bubble", 20, [Color("ffffff"), Color("c8f2ff")], 2.0, 0.12, false, -0.6)
	for i in _pieces.size():
		_sway(_pieces[i], i * 0.04, 5, 0.42, 0.16, 0.14)


# --- World Cultures finales (WorldCultures) ----------------------------------------------------------

## A shrine gate as wide as the board: tapered pillars just outside its edges, a tie beam and a top
## beam with sweeping ends, black on top, and a plaque in the middle.
func _gate_parts(span: float, h: float, red: String, black: String) -> Array:
	var parts: Array = []
	for x: float in [-span, span]:
		parts.append(PropKit.pt(red, ShapeKit.cylinder(0.16, 0.19, h, 14), Vector3(x, h * 0.5, 0.0)))
		parts.append(PropKit.pt(black, ShapeKit.cylinder(0.24, 0.25, 0.3, 14), Vector3(x, 0.15, 0.0)))
	parts.append(PropKit.pt(red, ShapeKit.box(Vector3(span * 2.0 + 0.9, 0.24, 0.2), 0.04, 0.02), Vector3(0.0, h * 0.8, 0.0)))
	parts.append(PropKit.pt(red, ShapeKit.box(Vector3(span * 2.0 + 1.2, 0.3, 0.3), 0.04, 0.02), Vector3(0.0, h + 0.05, 0.0)))
	parts.append(PropKit.pt(red, ShapeKit.box(Vector3(span * 2.0, 0.28, 0.38), 0.04, 0.02), Vector3(0.0, h + 0.4, 0.0)))
	parts.append(PropKit.pt(black, ShapeKit.box(Vector3(span * 2.0, 0.2, 0.42), 0.04, 0.02), Vector3(0.0, h + 0.62, 0.0)))
	for side: float in [-1.0, 1.0]:
		var bend := Vector3(0.0, 0.0, side * 0.22)
		parts.append(PropKit.pt(red, ShapeKit.box(Vector3(1.4, 0.28, 0.38), 0.04, 0.02), Vector3(side * (span + 0.6), h + 0.5, 0.0), bend))
		parts.append(PropKit.pt(black, ShapeKit.box(Vector3(1.45, 0.2, 0.42), 0.04, 0.02), Vector3(side * (span + 0.63), h + 0.72, 0.0), bend))
	parts.append(PropKit.pt(red, ShapeKit.box(Vector3(0.24, 0.6, 0.18), 0.03, 0.01), Vector3(0.0, h + 0.4 - 0.4, 0.0)))
	parts.append(PropKit.pt(black, ShapeKit.box(Vector3(0.62, 0.78, 0.22), 0.04, 0.02), Vector3(0.0, h * 0.8 + 0.5, 0.02)))
	parts.append(PropKit.pt("e8b43a", ShapeKit.box(Vector3(0.44, 0.6, 0.24), 0.03, 0.01), Vector3(0.0, h * 0.8 + 0.5, 0.03), Vector3.ZERO, 0.0))
	return parts


func _act_shrine_gate() -> void:
	# The gate rises out of the board along the middle line, facing the winner; cherry petals pour
	# through it and the army bows, then hops for joy.
	var gate := _prop("finale_shrine_gate", _gate_parts(4.95, 2.4, "e0442e", "2b2326"))
	_face(gate)
	var rest := _toward_middle(2.15)
	gate.position = rest - Vector3(0.0, 4.2, 0.0)
	var t := _tween()
	t.tween_property(gate, "position", rest, 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var petals := [Color("ffffff"), Color("ffd6e6"), Color("ffb3cf"), Color("ff8fb8", 0.0)]
	_after(0.55, func() -> void:
		var gust := _particles("petal", 90, 1.8, 0.24, petals, rest + Vector3(0.0, 2.2, 0.0))
		gust.one_shot = true
		gust.explosiveness = 0.55
		gust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		gust.emission_box_extents = Vector3(4.2, 1.2, 0.2)
		gust.direction = Vector3(0.0, -0.2, _back)
		gust.spread = 30.0
		gust.initial_velocity_min = 1.8
		gust.initial_velocity_max = 3.2
		gust.gravity = Vector3(0.0, -0.9, 0.0)
		gust.angular_velocity_min = -300.0
		gust.angular_velocity_max = 300.0
		gust.emitting = true
		_burst("sparkle", rest + Vector3(0.0, 2.8, 0.0), 24, [Color("ffffff"), Color("fff0c8"), Color("e8b43a")], 2.4, -0.6, 1.2, 0.16))
	_rain("petal", 36, [Color("ffe3ee"), Color("ffb3d1"), Color("ff8fb8")], 2.2, 0.18, false, -0.7)
	for piece: Piece3D in _pieces:
		var lag := (piece.position.x + 4.0) * 0.04
		_bow(piece, 0.8 + lag, 0.5, 0.25)
		_hop(piece, 1.75 + lag, 0.32, 0.38)


## A carnival fan of plumes on a gold pole, built facing +z.
func _plume_fan(colors: Array) -> Array:
	var parts: Array = [PropKit.pt("ffcf1f", ShapeKit.cylinder(0.06, 0.08, 1.6, 10), Vector3(0.0, 0.8, 0.0))]
	for k in 9:
		var ang := lerpf(-1.1, 1.1, k / 8.0)
		var dir := Vector3(sin(ang), cos(ang), 0.0)
		parts.append(PropKit.pt(colors[k % colors.size()], ShapeKit.sphere(0.16, 1.4, 12), Vector3(0.0, 1.6, 0.0) + dir * 0.75, Vector3(0.0, 0.0, -ang), 0.02))
		parts.append(PropKit.pt("ffcf1f|g0.6", ShapeKit.sphere(0.07, -1.0, 8), Vector3(0.0, 1.6, 0.05) + dir * 1.45, Vector3.ZERO, 0.0))
	parts.append(PropKit.pt("ffcf1f|g0.4", ShapeKit.sphere(0.22, -1.0, 14), Vector3(0.0, 1.6, 0.06)))
	return parts


func _act_samba() -> void:
	var colors := ["ff3d8a", "ffdf3f", "12a05a", "1f6fd8", "ff8a1f", "b04aff"]
	for side: float in [-1.0, 1.0]:
		var fan := _prop("finale_plume_fan_%d" % int(side), _plume_fan(colors if side < 0.0 else colors.slice(3) + colors.slice(0, 3)))
		_face(fan)
		fan.position = _center + Vector3(side * 5.5, 0.0, 0.0)
		_grow(fan, 0.1 + (0.15 if side > 0.0 else 0.0), 0.35, Vector3.ONE * 1.5)
		var swing := _tween()
		swing.tween_interval(0.5)
		for beat in 5:
			swing.tween_property(fan, "rotation:z", side * 0.18 * (1.0 if beat % 2 == 0 else -1.0), 0.36).set_trans(Tween.TRANS_SINE)
	for k in 4:
		_after(0.3 + k * 0.5, func() -> void:
			var at := _center + Vector3((-4.0 if k % 2 == 0 else 4.0), 1.2, 0.0)
			_burst("square", at, 26, [Color.WHITE, Color.WHITE], 3.2, -2.6, 1.3, 0.13, 70.0, true))
	var plumes := _rain("dot", 30, [Color.WHITE, Color.WHITE, Color(1, 1, 1, 0.0)], 2.2, 0.3, false, -0.6)
	plumes.material_override = FxSprites.particle_material("feather")
	plumes.color_initial_ramp = FxTextures.gradient([Color("ff3d8a"), Color("ffdf3f"), Color("12a05a"), Color("1f6fd8"), Color("ff8a1f")], false)
	for i in _pieces.size():
		var piece: Piece3D = _pieces[i]
		_sway(piece, 0.25 + (i % 2) * 0.08, 6, 0.36, 0.24, 0.14)
		if i % 3 == 0:
			_hop(piece, 1.4 + (i % 4) * 0.05, 0.35, 0.36)


## The firebird of the fairy tales: a glowing body, a golden crest, flapping wings and a long
## trail of plumes, built facing +z.
func _firebird() -> Node3D:
	var bird := _prop("finale_firebird_body", [
		PropKit.pt("ff7a1a|g0.8", ShapeKit.sphere(0.22, 0.5, 14), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("ffb02a|g0.8", ShapeKit.sphere(0.14, -1.0, 12), Vector3(0.0, 0.12, 0.26)),
		PropKit.pt("ffe06a|g1.0", ShapeKit.cone(0.05, 0.12, 6), Vector3(0.0, 0.12, 0.42), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("1d1736", ShapeKit.sphere(0.025, -1.0, 6), Vector3(0.09, 0.16, 0.32), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.025, -1.0, 6), Vector3(-0.09, 0.16, 0.32), Vector3.ZERO, 0.0),
		PropKit.pt("ffe06a|g1.2", ShapeKit.sphere(0.035, 0.2, 6), Vector3(0.0, 0.3, 0.24), Vector3(-0.4, 0.0, 0.0), 0.0),
		PropKit.pt("ffe06a|g1.2", ShapeKit.sphere(0.035, 0.18, 6), Vector3(0.06, 0.28, 0.22), Vector3(-0.4, 0.0, -0.4), 0.0),
		PropKit.pt("ffe06a|g1.2", ShapeKit.sphere(0.035, 0.18, 6), Vector3(-0.06, 0.28, 0.22), Vector3(-0.4, 0.0, 0.4), 0.0),
	])
	var plumes := ["ff4a1a|g0.9", "ffcf3f|g0.9", "d8342c|g0.9", "ff8a1a|g0.9", "ffe06a|g1.0"]
	var tail: Array = []
	for k in 5:
		var spread := (k - 2) * 0.22
		tail.append(PropKit.pt(plumes[k], ShapeKit.sphere(0.07, 0.9, 10), Vector3(sin(spread) * 0.45, -0.05 + absf(k - 2) * 0.04, -0.6 - cos(spread) * 0.12),
			Vector3(PI / 2.0 - 0.15, spread, 0.0), 0.015))
		tail.append(PropKit.pt("ffe06a|g1.2", ShapeKit.sphere(0.06, -1.0, 8), Vector3(sin(spread) * 0.9, -0.1 + absf(k - 2) * 0.06, -1.04 - cos(spread) * 0.1), Vector3.ZERO, 0.0))
	var tail_node := PropKit.model("finale_firebird_tail", tail)
	bird.add_child(tail_node)
	for side: float in [-1.0, 1.0]:
		var wing := PropKit.model("finale_firebird_wing", [PropKit.pt("ff9a2a|g0.7", ShapeKit.prism(PackedVector2Array([Vector2(0.0, -0.12), Vector2(0.0, 0.14),
			Vector2(0.62, 0.02), Vector2(0.48, -0.1)]), 0.03, 0.01), Vector3.ZERO, Vector3(-PI / 2.0, 0.0, 0.0), 0.015)])
		var hinge := Node3D.new()
		hinge.position = Vector3(side * 0.16, 0.06, 0.0)
		hinge.scale = Vector3(side, 1.0, 1.0)
		hinge.add_child(wing)
		bird.add_child(hinge)
		var flap := _tween().set_loops(8)
		flap.tween_property(hinge, "rotation:z", 0.7, 0.16).set_trans(Tween.TRANS_SINE)
		flap.tween_property(hinge, "rotation:z", -0.5, 0.16).set_trans(Tween.TRANS_SINE)
	var sparks := FxTextures.particles("sparkle", true, _amount(60), 0.9, 0.2 * PARTICLE_SCALE)
	sparks.local_coords = false
	sparks.position = Vector3(0.0, 0.0, -0.6)
	sparks.direction = Vector3(0.0, -0.3, -1.0)
	sparks.spread = 40.0
	sparks.initial_velocity_min = 0.3
	sparks.initial_velocity_max = 0.9
	sparks.gravity = Vector3(0.0, -0.8, 0.0)
	sparks.color_ramp = FxTextures.gradient([Color("fff6c8"), Color("ffcf3f"), Color("ff6a1a", 0.0)])
	sparks.emitting = true
	bird.add_child(sparks)
	return bird


func _act_firebird() -> void:
	var bird := _firebird()
	bird.scale = Vector3.ONE * 1.6
	var c := _center
	var b := _back
	var path := func(u: float) -> Vector3:
		if u < 0.7:
			var v := u / 0.7
			return c + Vector3(lerpf(-7.5, 6.0, v), 2.6 + sin(v * PI) * 0.8, b * (0.6 - sin(v * PI) * 1.2))
		var w := (u - 0.7) / 0.3
		return c + Vector3(6.0 - sin(w * PI) * 2.5, 3.4 + w * 2.6, b * (0.6 + sin(w * PI) * 1.4))
	bird.position = path.call(0.0)
	_fly(bird, path, 0.0, 2.3, true)
	_after(2.2, func() -> void:
		if is_instance_valid(bird):
			_burst("sparkle", bird.global_position, 50, [Color("ffffff"), Color("ffe06a"), Color("ff8a1a")], 3.4, -1.0, 1.2, 0.22)
			bird.visible = false)
	_rain("sparkle", 30, [Color("fff6c8"), Color("ffcf3f"), Color("ff8a1a")], 2.2, 0.14, false, -0.8)
	for piece: Piece3D in _pieces:
		var when := clampf((piece.position.x + 7.5) / 13.5, 0.0, 1.0) * 1.6 * 0.7
		_hop(piece, 0.15 + when, 0.4)


func _act_kite_festival() -> void:
	var looks := [["1d3a8a", "ffcf3f", "e8243e", "fff6e4"], ["8a1a2e", "3ac8b8", "ffcf3f", "fff6e4"], ["1f6a3a", "ff8a1f", "ffcf3f", "e8243e"], ["e8243e", "fff6e4", "1d3a8a", "ffcf3f"]]
	for i in 4:
		var look: Array = looks[i]
		var parts: Array = []
		for k in 4:
			parts.append(PropKit.pt(look[k], ShapeKit.prism(WorldProps.wau_outline(0.55 * (1.0 - k * 0.2)), 0.02, 0.005), Vector3(0.0, 0.0, 0.01 * k), Vector3.ZERO, 0.016 if k == 0 else 0.0))
		parts.append(PropKit.pt("c8a070", ShapeKit.cylinder(0.01, 0.01, 0.9, 4), Vector3(0.0, 0.06, -0.01), Vector3.ZERO, 0.0))
		var kite := _prop("finale_wau_%d" % i, parts)
		_face(kite)
		var x := -4.5 + i * 3.0
		var rest := _center + Vector3(x, 2.6 + (i % 2) * 0.7, 1.0 * _back)
		kite.position = rest - Vector3(0.0, 3.0, 0.0)
		kite.rotation.x = -0.3 * _back
		var t := _tween()
		t.tween_interval(0.1 + i * 0.15)
		t.tween_property(kite, "position", rest, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		for beat in 3:
			t.tween_property(kite, "rotation:z", 0.25 * (1.0 if (beat + i) % 2 == 0 else -1.0), 0.45).set_trans(Tween.TRANS_SINE)
	var petals := _rain("petal", 50, [Color("ff6a7a"), Color("e8243e"), Color("c81a30")], 2.2, 0.2, false, -0.6)
	petals.tangential_accel_min = 2.0
	petals.tangential_accel_max = 3.0
	for i in _pieces.size():
		_hop(_pieces[i], 0.7 + (i % 5) * 0.08, 0.4)
		_hop(_pieces[i], 1.5 + (i % 5) * 0.08, 0.3)


func _act_shadow_play() -> void:
	var puppet := ToppersLibrary.build("finale/gunungan", {"parts": WorldProps._gunungan_parts(2.4)})  # Topper parts (coloured roles).
	add_child(puppet)
	_face(puppet)
	var rest := _toward_middle(2.1)
	puppet.position = rest - Vector3(0.0, 2.6, 0.0)
	var t := _tween()
	t.tween_property(puppet, "position", rest + Vector3(0.0, 0.3, 0.0), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for k in 4:
		t.tween_property(puppet, "rotation:y", (0.0 if _back > 0.0 else PI) + 0.5 * (1.0 if k % 2 == 0 else -1.0), 0.4).set_trans(Tween.TRANS_SINE)
	var glow := _burst("glow_ring", rest + Vector3(0.0, 1.4, -0.2 * _back), 2, [Color(1.0, 0.8, 0.4, 0.6), Color(1.0, 0.6, 0.2, 0.0)], 0.0, 0.0, 2.4, 2.6)
	glow.one_shot = false
	_after(2.0, func() -> void: glow.emitting = false)
	_rain("sparkle", 30, [Color("fff6c8"), Color("ffcf3f"), Color("ff8a1a")], 2.2, 0.14, false, -0.6)
	for i in _pieces.size():
		_sway(_pieces[i], 0.5 + (i % 3) * 0.06, 4, 0.45, 0.16, 0.06)


func _act_rangoli() -> void:
	var colours := ["ff3d8a", "ff8a1f", "ffd23f", "27b86a", "2f8ae8", "8a4ad6"]
	var parts: Array = []
	for ring in 3:
		var r := 0.9 + ring * 1.0
		var n := 8 + ring * 4
		for k in n:
			var ang := TAU * k / n + ring * 0.2
			parts.append(PropKit.pt(colours[(ring * 2 + k % 2) % colours.size()], ShapeKit.sphere(0.22, 0.04, 10), Vector3(cos(ang) * r, 0.0, sin(ang) * r),
				Vector3(0.0, -ang, 0.0), 0.0))
	var rangoli := Node3D.new()
	add_child(rangoli)
	rangoli.position = _center + Vector3(0.0, 0.06, 0.0)
	for ring in 3:
		var bloom := PropKit.model("finale_rangoli_%d" % ring, parts.filter(func(d: Dictionary) -> bool:
			var at: Vector3 = (d["xf"] as Transform3D).origin
			return absf(Vector2(at.x, at.z).length() - (0.9 + ring * 1.0)) < 0.3))
		bloom.scale = Vector3(1.0, 1.0, 0.55) * 0.01
		rangoli.add_child(bloom)
		var t := _tween()
		t.tween_interval(0.15 + ring * 0.3)
		t.tween_property(bloom, "scale", Vector3(1.0, 1.0, 0.55) * 1.2, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(bloom, "rotation:y", 0.6 * (1.0 if ring % 2 == 0 else -1.0), 1.6)
	for k in 12:
		var ang := TAU * k / 12.0
		var spot := _center + Vector3(cos(ang) * 4.1, 0.1, sin(ang) * 2.2)
		_after(0.8 + k * 0.06, func() -> void:
			_burst("flame", spot, 3, [Color("fff6c8"), Color("ffcf3f"), Color("ff8a1f", 0.0)], 0.4, 0.8, 1.6, 0.22, 20.0))
	_after(1.2, func() -> void:
		_burst("sparkle", _center + Vector3(0.0, 0.4, 0.0), 50, [Color("ffffff"), Color("ffcf3f"), Color("ff8a1f")], 3.2, -1.5, 1.3, 0.2))
	for i in _pieces.size():
		_hop(_pieces[i], 1.3 + (i % 4) * 0.07, 0.35)


func _act_marigold() -> void:
	# Just the star from the Star Piñata topper (not its post), hung over the army.
	var star := ToppersLibrary.build("finale/pinata_star", {"parts": WorldProps._pinata()["anims"][0]["parts"]})
	add_child(star)
	var rest := _center + Vector3(0.0, 2.2, 0.0)
	star.position = rest + Vector3(0.0, 3.0, 0.0)
	star.scale = Vector3.ONE * 5.0
	var t := _tween()
	t.tween_property(star, "position", rest, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(star, "rotation:z", 0.3, 0.15)
	t.tween_property(star, "rotation:z", -0.3, 0.15)
	t.tween_property(star, "scale", Vector3.ONE * 6.0, 0.1)
	t.tween_property(star, "scale", Vector3.ONE * 0.01, 0.12)
	_after(0.85, func() -> void:
		_burst("square", rest + Vector3(0.0, 2.0, 0.0), 60, [Color.WHITE, Color.WHITE], 4.0, -4.0, 1.4, 0.14, 180.0, true)
		_burst("dot", rest + Vector3(0.0, 2.0, 0.0), 30, [Color("ff3d8a"), Color("ffd23f"), Color("27c98f"), Color("2f8ae8")], 3.0, -6.0, 1.2, 0.18))
	var petals := _rain("petal", 60, [Color("ffb020"), Color("ff8a1f"), Color("ffc81f")], 2.2, 0.2, false, -0.7)
	petals.angular_velocity_min = -300.0
	petals.angular_velocity_max = 300.0
	for i in _pieces.size():
		_hop(_pieces[i], 0.95 + (i % 5) * 0.05, 0.4)
		_sway(_pieces[i], 1.5, 3, 0.3, 0.18, 0.1)


func _act_fan_dance() -> void:
	var looks := [["ff6a9a", "fbf7ee"], ["2ab08a", "f0c030"], ["f0c030", "ff6a9a"], ["2a5ab8", "fbf7ee"], ["ff6a9a", "2ab08a"], ["2ab08a", "ff6a9a"]]
	for i in 6:
		var look: Array = looks[i]
		var parts: Array = []
		for k in 9:
			var ang := lerpf(-1.3, 1.3, k / 8.0)
			parts.append(PropKit.pt(look[k % 2], ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(-0.16, 0.9), Vector2(0.16, 0.9)]), 0.02, 0.004),
				Vector3(0.0, 0.0, 0.004 * k), Vector3(0.0, 0.0, -ang), 0.014))
		parts.append(PropKit.pt("f0c030", ShapeKit.sphere(0.06, -1.0, 8), Vector3(0.0, 0.0, 0.05), Vector3.ZERO, 0.0))
		var fan := _prop("finale_fan_%d" % i, parts)
		_face(fan)
		var x := -4.6 + i * 1.84
		# A row of fans behind the army (toward the middle line), so the cheering pieces stay in view.
		fan.position = _center + Vector3(x, 1.2 + absf(x) * 0.1, (-2.3 + absf(x) * 0.2) * _back)
		fan.scale = Vector3.ONE * 0.01
		var t := _tween()
		t.tween_interval(0.1 + i * 0.18)
		t.tween_property(fan, "scale", Vector3.ONE * 1.3, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		for beat in 3:
			t.tween_property(fan, "rotation:z", 0.3 * (1.0 if (beat + i) % 2 == 0 else -1.0), 0.32).set_trans(Tween.TRANS_SINE)
	var petals := _rain("petal", 50, [Color("ffe3ee"), Color("ff9ec7"), Color("f0c030")], 2.2, 0.2, false, -0.6)
	petals.tangential_accel_min = 2.0
	petals.tangential_accel_max = 3.0
	for i in _pieces.size():
		_sway(_pieces[i], 0.4 + (i % 6) * 0.05, 4, 0.4, 0.2, 0.1)


func _act_lantern_release() -> void:
	# Paper sky lanterns lift off from among the army one after another and float up and away,
	# glowing, while sparks drift down.
	var spots := _army_points(0.6)
	var count := mini(14, spots.size())
	for k in count:
		var lantern := _prop("finale_sky_lantern", [
			PropKit.pt("ffb860|g1.8", ShapeKit.cylinder(0.26, 0.2, 0.6, 12), Vector3(0, 0.3, 0)),
			PropKit.pt("ffd27a|g1.3", ShapeKit.cylinder(0.26, 0.26, 0.04, 12), Vector3(0, 0.6, 0), Vector3.ZERO, 0.0),
			PropKit.pt("fff2b0|g2.6", ShapeKit.sphere(0.07, -1.0, 8), Vector3(0, 0.04, 0), Vector3.ZERO, 0.0),
		])
		var from: Vector3 = spots[(k * 7) % spots.size()] + Vector3(0, 0.3, 0)
		lantern.position = from
		lantern.scale = Vector3.ONE * 0.01
		var t := _tween()
		t.tween_interval(0.1 + k * 0.1)
		t.tween_property(lantern, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(lantern, "position", from + Vector3(sin(k * 1.7) * 0.8, 4.2 + (k % 3) * 0.5, -0.6 * _back), 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	for i in _pieces.size():
		var piece: Piece3D = _pieces[i]
		var t := _tween()
		t.tween_interval(0.2 + (i % 7) * 0.08)
		t.tween_property(piece.rig(), "position:y", 0.3, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.tween_property(piece.rig(), "position:y", 0.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_rain("sparkle", 24, [Color("fff6c8"), Color("ffd27a"), Color("ff9a4a")], 2.2, 0.12, false, -0.4)


func _act_lantern_glow() -> void:
	var colours := ["ff4a3a", "ffc83a", "4ad87a", "4a8aff", "b85aff", "ff6ab8"]
	for k in 10:
		var colour: String = colours[k % colours.size()]
		var lantern := _prop("finale_silk_lantern_" + colour, [
			PropKit.pt("e8b43a", ShapeKit.cylinder(0.1, 0.1, 0.05, 10), Vector3(0, 0.3, 0)),
			PropKit.pt(colour + "|g1.1", ShapeKit.lathe(PackedVector2Array([Vector2(0.1, 0.0), Vector2(0.24, 0.12), Vector2(0.28, 0.28), Vector2(0.24, 0.44), Vector2(0.1, 0.56)]), 8),
				Vector3(0, -0.28, 0)),
			PropKit.pt("e8b43a", ShapeKit.cylinder(0.1, 0.1, 0.05, 10), Vector3(0, -0.3, 0)),
			PropKit.pt(colour, ShapeKit.cylinder(0.01, 0.05, 0.26, 6), Vector3(0, -0.46, 0), Vector3.ZERO, 0.0),
		])
		# An arc round the far side of the half (toward the middle line), clear of the camera.
		var ang := PI + PI * (k + 0.5) / 10.0
		var rest := _center + Vector3(cos(ang) * 4.4, 2.0 + (k % 2) * 0.4, sin(ang) * 2.4 * _back)
		lantern.position = rest - Vector3(0.0, 1.0, 0.0)
		_grow(lantern, 0.1 + k * 0.12, 0.3, Vector3.ONE * 1.3)
		var t := _tween()
		t.tween_interval(0.1 + k * 0.12)
		t.tween_property(lantern, "position", rest + Vector3(0.0, 0.8, 0.0), 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_burst("sparkle", _center + Vector3(0.0, 0.6, 0.0), 40, [Color("fff6c8"), Color("ffd27a"), Color("ff9a4a")], 1.4, 1.0, 1.8, 0.16)
	for i in _pieces.size():
		_hop(_pieces[i], 0.5 + (i % 5) * 0.1, 0.35)
		_hop(_pieces[i], 1.4 + (i % 5) * 0.1, 0.3)


func _act_dragon_kite() -> void:
	var c := _center
	var b := _back
	var path := func(u: float) -> Vector3:
		return c + Vector3(lerpf(-7.0, 7.0, u), 3.0 + sin(u * TAU * 1.5) * 0.6, b * (0.4 + sin(u * PI) * 1.0))
	var head := _prop("finale_kite_head", [
		PropKit.pt("d82a2a", ShapeKit.sphere(0.36, 0.6, 14), Vector3.ZERO),
		PropKit.pt("f0c030", ShapeKit.box(Vector3(0.4, 0.22, 0.3), 0.06, 0.02), Vector3(0.0, -0.08, 0.32)),
		PropKit.pt("ffffff", ShapeKit.sphere(0.09, -1.0, 8), Vector3(0.16, 0.12, 0.26)),
		PropKit.pt("ffffff", ShapeKit.sphere(0.09, -1.0, 8), Vector3(-0.16, 0.12, 0.26)),
		PropKit.pt("1d1736", ShapeKit.sphere(0.045, -1.0, 6), Vector3(0.17, 0.13, 0.33), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.045, -1.0, 6), Vector3(-0.17, 0.13, 0.33), Vector3.ZERO, 0.0),
		PropKit.pt("f0c030", ShapeKit.cone(0.06, 0.3, 6), Vector3(0.18, 0.4, -0.05), Vector3(-0.4, 0.0, -0.3)),
		PropKit.pt("f0c030", ShapeKit.cone(0.06, 0.3, 6), Vector3(-0.18, 0.4, -0.05), Vector3(-0.4, 0.0, 0.3)),
	])
	head.position = path.call(0.0)
	_fly(head, path, 0.0, 2.3, true)
	for i in 12:
		var colour := "d82a2a" if i % 2 == 0 else "f0c030"
		var disc := _prop("finale_kite_disc_" + colour, [PropKit.pt(colour, ShapeKit.cylinder(0.24, 0.24, 0.03, 16), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0)),
			PropKit.pt("2a9a5a", ShapeKit.cylinder(0.008, 0.008, 0.7, 4), Vector3.ZERO, Vector3(0.0, 0.0, PI / 2.0), 0.0)])
		var lag := (i + 1) * 0.035
		disc.position = path.call(0.0)
		disc.scale = Vector3.ONE * (1.0 - i * 0.04)
		_fly(disc, func(u: float) -> Vector3: return path.call(maxf(u - lag, 0.0)), 0.0, 2.3, true)
	_rain("petal", 40, [Color("ffd6e2"), Color("ff7a9a"), Color("e83a5a")], 2.2, 0.2, false, -0.6)
	for piece: Piece3D in _pieces:
		var when := clampf((piece.position.x + 7.0) / 14.0, 0.0, 1.0) * 2.0
		_hop(piece, 0.1 + when, 0.35)


func _act_bravo() -> void:
	# A curtain call: red velvet curtains part behind the army, BRAVO! rises between them, roses fly
	# in from the crowd and land among the pieces as they bow, twice.
	var b := _back
	var behind := _center + Vector3(0.0, 0.0, -2.5 * b)
	var rod := _prop("finale_curtain_rod", [PropKit.pt("e8b43a", ShapeKit.cylinder(0.06, 0.06, 8.4, 10), Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.0, PI / 2.0)),
		PropKit.pt("e8b43a", ShapeKit.sphere(0.14, -1.0, 10), Vector3(-4.25, 0.0, 0.0)), PropKit.pt("e8b43a", ShapeKit.sphere(0.14, -1.0, 10), Vector3(4.25, 0.0, 0.0))])
	rod.position = behind + Vector3(0.0, 2.95, 0.0)
	_grow(rod, 0.0, 0.25)
	var panel := [PropKit.pt("a8182a", ShapeKit.box(Vector3(2.6, 2.9, 0.08), 0.04, 0.01), Vector3(0.0, 1.45, 0.0)),
		PropKit.pt("e8b43a", ShapeKit.box(Vector3(2.62, 0.14, 0.1), 0.03, 0.01), Vector3(0.0, 0.07, 0.0), Vector3.ZERO, 0.012)]
	for k in 4:
		panel.append(PropKit.pt("7a1020", ShapeKit.box(Vector3(0.06, 2.7, 0.1), 0.02, 0.005), Vector3(-0.98 + k * 0.65, 1.45, 0.0), Vector3.ZERO, 0.0))
	for side: float in [-1.0, 1.0]:
		var curtain := _prop("finale_curtain", panel)
		_face(curtain)
		curtain.position = behind + Vector3(side * 1.3, 0.0, 0.0)
		_grow(curtain, 0.0, 0.25)
		var t := _tween()
		t.tween_interval(0.35)
		t.tween_property(curtain, "position:x", behind.x + side * 3.9, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var word := _label("BRAVO!", Color("ffd84a"), Color("7a1020"), 0.9)
	add_child(word)
	_face(word)
	word.position = behind + Vector3(0.0, 1.3, 0.2 * b)
	_grow(word, 0.75, 0.35)
	var rise := _tween()
	rise.tween_interval(0.75)
	rise.tween_property(word, "position:y", 1.75, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_after(0.85, func() -> void: _burst("sparkle", behind + Vector3(0.0, 1.6, 0.2 * b), 30, [Color.WHITE, Color("ffe58a")], 2.4, -0.8, 1.0, 0.2))
	# Roses thrown from the crowd.
	var rose := [PropKit.pt("c8102e", ShapeKit.sphere(0.09, 0.1, 12), Vector3(0.0, 0.0, 0.0)),
		PropKit.pt("e8304a", ShapeKit.torus(0.045, 0.1, 12, 4), Vector3(0.0, -0.02, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("3a8a3a", ShapeKit.cylinder(0.012, 0.012, 0.32, 6), Vector3(0.0, -0.2, 0.0)),
		PropKit.pt("3a8a3a", ShapeKit.sphere(0.05, 0.02, 8), Vector3(0.05, -0.16, 0.0), Vector3(0.0, 0.0, 0.6), 0.01)]
	for k in 10:
		var flower := _prop("finale_rose", rose)
		var from := _center + Vector3(randf_range(-3.5, 3.5), 2.2, 4.2 * b)
		var to := _center + Vector3(randf_range(-4.0, 4.0), 0.12, randf_range(-1.6, 1.6))
		flower.position = from
		flower.scale = Vector3.ONE * 1.3
		flower.rotation = Vector3(randf() * TAU, randf() * TAU, 0.0)
		_fly(flower, func(u: float) -> Vector3: return from.lerp(to, u) + Vector3(0.0, sin(u * PI) * 1.4, 0.0), 0.5 + k * 0.12, 0.7)
		var spin := _tween()
		spin.tween_interval(0.5 + k * 0.12)
		spin.tween_property(flower, "rotation:x", flower.rotation.x + TAU * 1.5, 0.7)
		spin.parallel().tween_property(flower, "rotation:z", PI / 2.0, 0.7)
	for pass_index in 2:
		for piece: Piece3D in _pieces:
			_bow(piece, 0.95 + pass_index * 0.8 + (piece.position.x + 4.0) * 0.03, 0.6, 0.1)
	_rain("petal", 36, [Color("ff4f6b"), Color("c8102e"), Color("ffd1dc")], 2.2, 0.2, false, -1.0)


func _act_musette() -> void:
	# A bal-musette: an accordion floats up behind the army squeezing out a tune, notes drift out,
	# and the pieces waltz, turning and swaying, under a shower of lavender petals.
	var b := _back
	var parts := [PropKit.pt("c8302a", ShapeKit.box(Vector3(0.22, 1.2, 0.5), 0.06, 0.02), Vector3(-0.62, 0.0, 0.0)),
		PropKit.pt("c8302a", ShapeKit.box(Vector3(0.3, 1.2, 0.5), 0.06, 0.02), Vector3(0.66, 0.0, 0.0)),
		PropKit.pt("fbf6ee", ShapeKit.box(Vector3(0.18, 1.05, 0.06), 0.02, 0.005), Vector3(0.7, 0.0, 0.26), Vector3.ZERO, 0.014),
		PropKit.pt("e8c060", ShapeKit.torus(0.09, 0.13, 14, 4), Vector3(-0.74, 0.1, 0.0), Vector3(0.0, 0.0, PI / 2.0), 0.0)]
	for k in 9:
		parts.append(PropKit.pt("1d1a22" if k % 2 == 0 else "e8e0f0", ShapeKit.box(Vector3(0.11, 1.15 - (k % 2) * 0.06, 0.48 - (k % 2) * 0.05), 0.02, 0.01),
			Vector3(-0.44 + k * 0.11, 0.0, 0.0), Vector3.ZERO, 0.014))
	for k in 6:
		parts.append(PropKit.pt("1d1a22", ShapeKit.box(Vector3(0.07, 0.04, 0.03), 0.005, 0.001), Vector3(0.68, -0.38 + k * 0.15, 0.3), Vector3.ZERO, 0.0))
	var accordion := _prop("finale_accordion", parts)
	_face(accordion)
	accordion.position = _center + Vector3(0.0, 1.9, -1.1 * b)
	_grow(accordion, 0.1, 0.3, Vector3.ONE * 1.7)
	var squeeze := _tween()
	squeeze.tween_interval(0.4)
	for k in 4:
		squeeze.tween_property(accordion, "scale:x", 2.1, 0.26).set_trans(Tween.TRANS_SINE)
		squeeze.tween_property(accordion, "scale:x", 1.45, 0.26).set_trans(Tween.TRANS_SINE)
	for k in 5:
		_after(0.45 + k * 0.4, func() -> void:
			_burst("note", _center + Vector3(randf_range(-0.8, 0.8), 2.3, -1.0 * b), 6, [Color("1d1a22"), Color("c8302a"), Color("6a4ab8")], 1.5, 0.8, 1.5, 0.26, 70.0))
	for i in _pieces.size():
		var piece: Piece3D = _pieces[i]
		var dir := 1.0 if i % 2 == 0 else -1.0
		_sway(piece, 0.35, 4, 0.5, 0.16 * dir, 0.1)
		if is_instance_valid(piece):
			var turn := _tween()
			turn.tween_interval(0.35 + (i % 4) * 0.05)
			for k in 2:
				turn.tween_property(piece.rig(), "rotation:y", 0.55 * dir, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				turn.tween_property(piece.rig(), "rotation:y", -0.55 * dir, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			turn.tween_property(piece.rig(), "rotation:y", 0.0, 0.3)
	var petals := _rain("petal", 40, [Color("b89ae8"), Color("8a6ad0"), Color("e0d0f8")], 2.2, 0.18, false, -0.7)
	petals.tangential_accel_min = 1.0
	petals.tangential_accel_max = 2.0


func _act_flamenco() -> void:
	# A guitar rises at the middle of the board and strums; the army stomps out the rhythm in three
	# quick waves from left to right, kicking up a little dust, under red carnation petals.
	var b := _back
	var guitar := ToppersLibrary.create("topper_spanish_guitar")
	add_child(guitar)
	_face(guitar)
	guitar.position = _center + Vector3(0.0, 0.0, -1.6 * b)
	_grow(guitar, 0.0, 0.35, Vector3.ONE * 4.2)
	var strum := _tween()
	strum.tween_interval(0.45)
	for k in 6:
		strum.tween_property(guitar, "rotation:z", 0.07 * (1.0 if k % 2 == 0 else -1.0), 0.15).set_trans(Tween.TRANS_SINE)
	strum.tween_property(guitar, "rotation:z", 0.0, 0.15)
	for k in 5:
		_after(0.45 + k * 0.35, func() -> void:
			_burst("note", _center + Vector3(randf_range(-0.5, 0.5), 2.2, -1.5 * b), 6, [Color("1d1a22"), Color("c8102e"), Color("d8a058")], 1.5, 0.6, 1.4, 0.24, 70.0))
	for wave in 3:
		for piece: Piece3D in _pieces:
			var when := 0.3 + wave * 0.7 + clampf((piece.position.x + 4.5) / 9.0, 0.0, 1.0) * 0.32
			_hop(piece, when, 0.22, 0.24)
		_after(0.55 + wave * 0.7, func() -> void:
			_burst("dot", _center + Vector3(0.0, 0.1, 0.0), 24, [Color("e8d8c0", 0.8), Color("c8b8a0", 0.6)], 1.4, -0.5, 0.8, 0.18, 90.0))
	_rain("petal", 42, [Color("e8102e"), Color("ff4a6a"), Color("fbf6ea")], 2.2, 0.2, false, -1.0)


func _act_maypole() -> void:
	# A maypole springs up behind the army with a flower crown; its ribbons fan out and whirl round
	# while the pieces skip in a ring-dance wave and petals and confetti fall.
	var b := _back
	var at := _center + Vector3(0.0, 0.0, -2.2 * b)
	var pole := _prop("finale_maypole", [PropKit.pt("fbf8f0", ShapeKit.cylinder(0.06, 0.09, 2.5, 10), Vector3(0.0, 1.25, 0.0)),
		PropKit.pt("3a8a3a", ShapeKit.torus(0.1, 0.26, 12, 6), Vector3(0.0, 2.5, 0.0)),
		PropKit.pt("ff7aa0", ShapeKit.sphere(0.1, -1.0, 8), Vector3(0.2, 2.56, 0.0)), PropKit.pt("f0c030", ShapeKit.sphere(0.1, -1.0, 8), Vector3(-0.2, 2.56, 0.0)),
		PropKit.pt("e8344a", ShapeKit.sphere(0.1, -1.0, 8), Vector3(0.0, 2.56, 0.2)), PropKit.pt("fbf8f0", ShapeKit.sphere(0.1, -1.0, 8), Vector3(0.0, 2.56, -0.2)),
		PropKit.pt("e8b43a", ShapeKit.sphere(0.09, -1.0, 8), Vector3(0.0, 2.62, 0.0))])
	pole.position = at
	_grow(pole, 0.0, 0.35)
	var colours := ["e8344a", "3a6ad8", "f0c030", "3aa85a", "ff7ab0", "fbf8f0"]
	var ribbons: Array = []
	for k in 12:
		var ang := TAU * k / 12.0
		var foot := Vector3(cos(ang) * 1.7, 0.45, sin(ang) * 1.7)
		var top := Vector3(0.0, 2.42, 0.0)
		ribbons.append(PropKit.pt(colours[k % colours.size()], ShapeKit.cylinder(0.025, 0.025, (foot - top).length(), 4), (foot + top) * 0.5,
			Basis(Quaternion(Vector3.UP, (top - foot).normalized())).get_euler(), 0.0))
	var whirl := _prop("finale_maypole_ribbons", ribbons)
	whirl.position = at
	_grow(whirl, 0.25, 0.35)
	var spin := _tween()
	spin.tween_interval(0.3)
	spin.tween_property(whirl, "rotation:y", TAU * 1.5, 2.2)
	for i in _pieces.size():
		var piece: Piece3D = _pieces[i]
		var phase := clampf((piece.position.x + 4.5) / 9.0, 0.0, 1.0)
		_hop(piece, 0.3 + phase * 0.4, 0.32, 0.36)
		_hop(piece, 1.2 + phase * 0.4, 0.32, 0.36)
		_sway(piece, 0.3, 4, 0.5, 0.12, 0.0)
	_rain("petal", 36, [Color("ffb0c8"), Color("ff7aa0"), Color("fbf8f0")], 2.2, 0.18, false, -0.8)
	_rain("dot", 24, [Color("e8344a"), Color("3a6ad8"), Color("f0c030"), Color("3aa85a")], 2.0, 0.12, false, -1.0)


func _act_cuckoo() -> void:
	# A big cuckoo clock rises behind the army and calls three times; the whole army hops on every
	# call while fir needles and golden sparks drift down.
	var b := _back
	var clock := ToppersLibrary.create("topper_cuckoo_clock")
	add_child(clock)
	_face(clock)
	clock.position = _center + Vector3(0.0, 0.0, -1.4 * b)
	_grow(clock, 0.0, 0.35, Vector3.ONE * 4.4)
	_play_topper(clock)
	for k in 3:
		var when := 0.6 + k * 0.6
		_after(when, func() -> void:
			var word := _label("CUCKOO!", Color("ffd84a"), Color("4a2a18"), 0.55)
			add_child(word)
			_face(word)
			word.position = _center + Vector3((1.7 if k % 2 == 0 else -1.7) * (1.0 if k < 2 else 0.0), 2.1, -1.0 * b)
			_grow(word, 0.0, 0.16)
			var rise := _tween()
			rise.tween_property(word, "position:y", word.position.y + 0.45, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			rise.tween_property(word, "scale", Vector3.ONE * 0.01, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			_burst("sparkle", word.position, 12, [Color.WHITE, Color("ffd84a")], 1.6, -0.6, 0.8, 0.16))
		for piece: Piece3D in _pieces:
			_hop(piece, when + 0.05 + absf(piece.position.x) * 0.02, 0.36, 0.38)
	_rain("leaf", 34, [Color("2a5a3a"), Color("3a7a4a"), Color("6a9a4a")], 2.2, 0.16, false, -0.9)


## Plays a topper's own moving parts (a cuckoo, a pendulum) for the length of the finale.
func _play_topper(toy: Node3D) -> void:
	var anims: Array = []
	for node: Node in toy.find_children("*", "Node3D", true, false):
		if node.has_meta("anim"):
			anims.append([node, node.get_meta("anim"), (node as Node3D).transform])
	var t := _tween()
	t.tween_method(func(time: float) -> void:
		for entry: Array in anims:
			if is_instance_valid(entry[0]):
				(entry[0] as Node3D).transform = (entry[2] as Transform3D) * Toppers3D.pose(entry[1], time), 0.0, DURATION, DURATION)


func _act_tulip_bloom() -> void:
	# Tulips spring up across the winner's half in a wave from one side to the other, striped by row
	# like a bulb field, sway in the breeze and burst into petals.
	var colours := ["e8243a", "ffd23f", "ff7ab0", "fbfaf6"]
	var tulips: Array[Node3D] = []
	for row in 4:
		var colour: String = colours[row]
		var parts := [PropKit.pt("4a9a3a", ShapeKit.cylinder(0.025, 0.03, 0.6, 6), Vector3(0.0, 0.3, 0.0)),
			PropKit.pt("4a9a3a", ShapeKit.sphere(0.06, 0.45, 8), Vector3(-0.06, 0.2, 0.0), Vector3(0.0, 0.0, 0.35), 0.012),
			PropKit.pt("4a9a3a", ShapeKit.sphere(0.06, 0.4, 8), Vector3(0.06, 0.18, 0.0), Vector3(0.0, 0.0, -0.35), 0.012),
			PropKit.pt(colour, ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.11, 0.04), Vector2(0.13, 0.15), Vector2(0.1, 0.25), Vector2(0.0, 0.17)]), 12), Vector3(0.0, 0.58, 0.0))]
		for k in 10:
			var x := -4.5 + k + (0.5 if row % 2 == 1 else 0.0)
			var tulip := _prop("finale_tulip_" + colour, parts)
			tulip.position = _center + Vector3(x, 0.0, (row - 1.5) * 1.0)
			tulips.append(tulip)
			var when := 0.1 + (x + 4.5) * 0.08 + row * 0.05
			_grow(tulip, when, 0.28, Vector3.ONE * 1.25)
			var sway := _tween()
			sway.tween_interval(when + 0.3)
			for beat in 3:
				sway.tween_property(tulip, "rotation:z", 0.15 * (1.0 if (beat + k) % 2 == 0 else -1.0), 0.35).set_trans(Tween.TRANS_SINE)
	for i in _pieces.size():
		_hop(_pieces[i], 0.3 + clampf((_pieces[i].position.x + 4.5) / 9.0, 0.0, 1.0) * 0.8, 0.4)
	_after(1.6, func() -> void:
		_burst("petal", _center + Vector3(0.0, 0.8, 0.0), 60, [Color("e8243a"), Color("ffd23f"), Color("ff7ab0"), Color("fbfaf6")], 3.0, -1.2, 1.2, 0.22))
	_rain("petal", 30, [Color("e8243a"), Color("ffd23f"), Color("ff7ab0")], 2.2, 0.18, false, -0.8)


func _act_ceili() -> void:
	# A fiddle plays a reel behind the army and the pieces dance: rows take turns skipping on the spot
	# and stepping side to side, with notes and green and gold confetti in the air.
	var b := _back
	var body := PackedVector2Array()
	for k in 24:
		var t := TAU * k / 24.0
		var r := 0.32 + 0.1 * cos(2.0 * t)
		body.append(Vector2(sin(t) * r * 0.9, cos(t) * r * 1.3))
	var fiddle := _prop("finale_fiddle", [PropKit.pt("a8582a", ShapeKit.prism(body, 0.16, 0.03), Vector3.ZERO, Vector3.ZERO, 0.02),
		PropKit.pt("2a1810", ShapeKit.box(Vector3(0.1, 0.7, 0.06), 0.02, 0.005), Vector3(0.0, 0.72, 0.03)),
		PropKit.pt("a8582a", ShapeKit.torus(0.03, 0.07, 10, 4), Vector3(0.0, 1.12, 0.03), Vector3(0.0, PI / 2.0, 0.0), 0.012),
		PropKit.pt("1d1418", ShapeKit.box(Vector3(0.025, 0.14, 0.04), 0.008, 0.002), Vector3(-0.1, 0.05, 0.09), Vector3.ZERO, 0.0),
		PropKit.pt("1d1418", ShapeKit.box(Vector3(0.025, 0.14, 0.04), 0.008, 0.002), Vector3(0.1, 0.05, 0.09), Vector3.ZERO, 0.0),
		PropKit.pt("2a1810", ShapeKit.box(Vector3(0.16, 0.05, 0.04), 0.01, 0.003), Vector3(0.0, -0.18, 0.09), Vector3.ZERO, 0.0),
		PropKit.pt("f6f2ea", ShapeKit.box(Vector3(0.06, 1.0, 0.012), 0.004, 0.001), Vector3(0.0, 0.32, 0.1), Vector3.ZERO, 0.0)])
	fiddle.position = _center + Vector3(0.0, 1.5, -1.5 * b)
	fiddle.rotation = Vector3(0.0, 0.0 if b > 0.0 else PI, -0.5)
	_grow(fiddle, 0.0, 0.3, Vector3.ONE * 1.5)
	var bow := _prop("finale_fiddle_bow", [PropKit.pt("5a3420", ShapeKit.cylinder(0.018, 0.018, 1.6, 6), Vector3.ZERO, Vector3(0.0, 0.0, PI / 2.0), 0.012),
		PropKit.pt("f6f2ea", ShapeKit.cylinder(0.008, 0.008, 1.5, 4), Vector3(0.0, -0.06, 0.0), Vector3(0.0, 0.0, PI / 2.0), 0.0)])
	var bow_at := _center + Vector3(0.0, 1.6, -1.3 * b)
	bow.position = bow_at
	bow.rotation.z = 0.35
	_grow(bow, 0.15, 0.3, Vector3.ONE * 1.3)
	var saw := _tween()
	saw.tween_interval(0.4)
	for k in 6:
		saw.tween_property(bow, "position:x", bow_at.x + (0.5 if k % 2 == 0 else -0.5), 0.17).set_trans(Tween.TRANS_SINE)
	for k in 5:
		_after(0.45 + k * 0.38, func() -> void:
			_burst("note", _center + Vector3(randf_range(-0.6, 0.6), 2.3, -1.4 * b), 6, [Color("1d1a22"), Color("1f7a4a"), Color("e8b84a")], 1.5, 0.6, 1.4, 0.24, 70.0))
	for i in _pieces.size():
		var piece: Piece3D = _pieces[i]
		var row := int(round(piece.position.z * _back))
		if row % 2 == 0:
			_hop(piece, 0.35, 0.3, 0.3)
			_hop(piece, 0.7, 0.3, 0.3)
			_sway(piece, 1.1, 3, 0.36, 0.18, 0.06)
		else:
			_sway(piece, 0.35, 3, 0.36, 0.18, 0.06)
			_hop(piece, 1.4, 0.3, 0.3)
			_hop(piece, 1.75, 0.3, 0.3)
	_rain("square", 40, [Color("1f7a4a"), Color("e8b84a"), Color("fbf9ef"), Color("5aa84a")], 2.2, 0.16, false, -1.2)


func _act_dawn_balloons() -> void:
	# Striped hot-air balloons swell up from among the army and rise into a golden morning sky, their
	# burners flaring; the pieces jump to wave them off.
	var looks := [["e8342c", "ffd23f"], ["2a6ad8", "fbf6ea"], ["1a9aa0", "ff8a2a"], ["8a4ad6", "ff7ab0"], ["ffd23f", "e8342c"], ["fbf6ea", "1a9aa0"]]
	var prof := [Vector2(0.1, 0.0), Vector2(0.2, 0.12), Vector2(0.36, 0.34), Vector2(0.45, 0.6), Vector2(0.43, 0.84), Vector2(0.28, 1.02), Vector2(0.0, 1.08)]
	for k in 6:
		var look: Array = looks[k]
		var parts := [PropKit.pt("8a5a30", ShapeKit.box(Vector3(0.16, 0.14, 0.16), 0.02, 0.006), Vector3(0, 0.07, 0)),
			PropKit.pt("ffb83a|g2.4", ShapeKit.sphere(0.05, 0.1, 8), Vector3(0, 0.22, 0), Vector3.ZERO, 0.0)]
		for n in prof.size() - 1:
			parts.append(PropKit.pt(look[n % 2], ShapeKit.lathe(PackedVector2Array([prof[n], prof[n + 1]]), 16), Vector3(0, 0.3, 0)))
		for n in 4:
			var ang := PI / 4.0 + n * PI / 2.0
			parts.append(PropKit.pt("3a2a22", ShapeKit.cylinder(0.006, 0.006, 0.18, 3), Vector3(cos(ang) * 0.09, 0.22, sin(ang) * 0.09), Vector3.ZERO, 0.0))
		var balloon := _prop("finale_balloon_%d" % k, parts)
		# They lift off just ahead of the army, not among it, so they never fill the view.
		var from := _center + Vector3(-3.3 + k * 1.3, 0.2, -randf_range(1.6, 2.4) * _back)
		balloon.position = from
		_grow(balloon, 0.1 + k * 0.1, 0.4, Vector3.ONE * 1.15)
		var to := from + Vector3(randf_range(-0.6, 0.6), 3.4 + (k % 3) * 0.6, -1.4 * _back)
		_fly(balloon, func(u: float) -> Vector3: return from.lerp(to, u * u * (3.0 - 2.0 * u)), 0.5 + k * 0.1, 2.0)
		_after(0.6 + k * 0.1, func() -> void: _burst("sparkle", balloon.position + Vector3(0, 0.4, 0), 10, [Color("fff2b0"), Color("ffb83a")], 1.2, -0.5, 0.7, 0.18))
	for piece: Piece3D in _pieces:
		_hop(piece, 0.6 + absf(piece.position.x) * 0.04, 0.45)
		_hop(piece, 1.4 + absf(piece.position.x) * 0.04, 0.35)
	_rain("sparkle", 30, [Color("fff2b0"), Color("ffd27a"), Color("ff9a5a")], 2.2, 0.16, false, -0.4)


func _act_condor_flight() -> void:
	# A condor glides in low over the far side of the board toward the army on wings spread wide,
	# banking and beating them slowly; the pieces hop and woven-colour confetti falls.
	var b := _back
	var body := _prop("finale_condor", [
		PropKit.pt("2a2428", ShapeKit.capsule(0.11, 0.5, 12), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0), 0.014),
		PropKit.pt("fbfaf6", ShapeKit.torus(0.06, 0.11, 14, 6), Vector3(0.0, 0.02, -0.2), Vector3(PI / 2.0, 0.0, 0.0), 0.01),
		PropKit.pt("d8a090", ShapeKit.sphere(0.07, 0.08, 12), Vector3(0.0, 0.04, -0.3), Vector3.ZERO, 0.01),
		PropKit.pt("f2e0b0", ShapeKit.cone(0.025, 0.07, 8), Vector3(0.0, 0.03, -0.38), Vector3(-PI / 2.0, 0.0, 0.0), 0.008),
		PropKit.pt("2a2428", ShapeKit.box(Vector3(0.2, 0.03, 0.18), 0.03, 0.006), Vector3(0.0, 0.0, 0.3), Vector3.ZERO, 0.01),
	])
	var wing := PackedVector2Array([Vector2(0.0, -0.18), Vector2(0.5, -0.17), Vector2(0.9, -0.1), Vector2(1.05, 0.0), Vector2(0.98, 0.06), Vector2(1.02, 0.11),
		Vector2(0.9, 0.13), Vector2(0.93, 0.19), Vector2(0.8, 0.19), Vector2(0.79, 0.25), Vector2(0.62, 0.23), Vector2(0.0, 0.17)])
	var wings: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var pivot := Node3D.new()
		body.add_child(pivot)
		var flap := PropKit.model("finale_condor_wing", [PropKit.pt("2a2428", ShapeKit.prism(wing, 0.04, 0.012), Vector3.ZERO, Vector3.ZERO, 0.012),
			PropKit.pt("fbfaf6", ShapeKit.box(Vector3(0.4, 0.06, 0.045), 0.02, 0.006), Vector3(0.45, -0.07, 0.0), Vector3.ZERO, 0.0)])
		flap.rotation = Vector3(PI / 2.0, 0.0, 0.0)
		flap.scale = Vector3(side, 1.0, 1.0)
		pivot.add_child(flap)
		pivot.position = Vector3(side * 0.06, 0.04, -0.05)
		wings.append(pivot)
	# It glides in over the far side toward the winner, low over the middle of the board, so its
	# wings show spread wide from above.
	body.rotation = Vector3(-0.45, PI if b > 0.0 else 0.0, 0.0)
	var from := _center + Vector3(-1.6, 1.3, -4.0 * b)
	var to := _center + Vector3(1.4, 2.1, -1.4 * b)
	body.position = from
	_grow(body, 0.05, 0.35, Vector3.ONE * 1.3)
	_fly(body, func(u: float) -> Vector3: return from.lerp(to, u) + Vector3(sin(u * TAU) * 0.5, sin(u * PI) * 0.4, 0.0), 0.2, 2.3)
	var bank := _tween()
	bank.tween_interval(0.2)
	bank.tween_property(body, "rotation:z", 0.3, 0.6).set_trans(Tween.TRANS_SINE)
	bank.tween_property(body, "rotation:z", -0.3, 1.1).set_trans(Tween.TRANS_SINE)
	bank.tween_property(body, "rotation:z", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	for k in wings.size():
		var pivot: Node3D = wings[k]
		var side := -1.0 if k == 0 else 1.0
		var beat := _tween()
		beat.tween_interval(0.2)
		for n in 3:
			beat.tween_property(pivot, "rotation:z", side * 0.45, 0.32).set_trans(Tween.TRANS_SINE)
			beat.tween_property(pivot, "rotation:z", -side * 0.25, 0.32).set_trans(Tween.TRANS_SINE)
		beat.tween_property(pivot, "rotation:z", side * 0.1, 0.3).set_trans(Tween.TRANS_SINE)
	for piece: Piece3D in _pieces:
		_hop(piece, 0.4 + (piece.position.x + 4.5) * 0.06, 0.4)
		_hop(piece, 1.3 + (piece.position.x + 4.5) * 0.06, 0.32)
	_after(0.6, func() -> void: _burst("leaf", body.position, 8, [Color("2a2428"), Color("4a4448")], 1.0, -0.6, 1.2, 0.2))
	_rain("square", 36, [Color("c8306a"), Color("f2b42a"), Color("1a8a8a"), Color("f07a2a")], 2.2, 0.15, false, -1.0)


func _act_tango_dip() -> void:
	# A bandoneón plays behind the army, its bellows opening and closing; the pieces pair up, step
	# sharply side to side on the beat and finish in a dramatic dip under falling rose petals.
	var b := _back
	# The bandoneón: two wooden ends with pearl buttons and a red-edged bellows between them that
	# stretches as the ends draw apart. Turned a little so one end's buttons show.
	var squeeze := Node3D.new()
	add_child(squeeze)
	squeeze.position = _center + Vector3(0.0, 1.3, -1.5 * b)
	squeeze.rotation = Vector3(-0.2 * b, (0.0 if b > 0.0 else PI) + 0.45, 0.0)
	_grow(squeeze, 0.05, 0.3, Vector3.ONE * 1.9)
	var folds: Array = []
	for k in 8:
		var x := -0.25 + (k + 0.5) * 0.5 / 8.0
		folds.append(PropKit.pt("1d1a22" if k % 2 == 0 else "2e2a34", ShapeKit.box(Vector3(0.34, 0.34, 0.0625), 0.02, 0.006), Vector3(x, 0.0, 0.0), Vector3(0.0, PI / 2.0, 0.0), 0.012))
		folds.append(PropKit.pt("c8102e", ShapeKit.box(Vector3(0.352, 0.352, 0.012), 0.02, 0.003), Vector3(x + 0.031, 0.0, 0.0), Vector3(0.0, PI / 2.0, 0.0), 0.0))
	var bellows := PropKit.model("finale_bandoneon_bellows", folds)
	squeeze.add_child(bellows)
	var ends: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var parts := [PropKit.pt("3a2418", ShapeKit.box(Vector3(0.4, 0.4, 0.14), 0.05, 0.014), Vector3.ZERO, Vector3(0.0, PI / 2.0, 0.0), 0.016),
			PropKit.pt("e8c060", ShapeKit.box(Vector3(0.36, 0.36, 0.02), 0.04, 0.006), Vector3(side * 0.072, 0.0, 0.0), Vector3(0.0, PI / 2.0, 0.0), 0.0),
			PropKit.pt("3a2418", ShapeKit.box(Vector3(0.32, 0.32, 0.02), 0.035, 0.006), Vector3(side * 0.08, 0.0, 0.0), Vector3(0.0, PI / 2.0, 0.0), 0.0)]
		for k in 9:
			parts.append(PropKit.pt("fbf6ee", ShapeKit.sphere(0.026, -1.0, 8), Vector3(side * 0.092, -0.09 + (k / 3) * 0.09, -0.09 + (k % 3) * 0.09), Vector3.ZERO, 0.0))
		parts.append(PropKit.pt("c8102e", ShapeKit.box(Vector3(0.06, 0.3, 0.03), 0.01, 0.004), Vector3(side * 0.02, 0.0, 0.215), Vector3.ZERO, 0.006))
		var end := PropKit.model("finale_bandoneon_end_%s" % ("l" if side < 0.0 else "r"), parts)
		end.position.x = side * 0.32
		squeeze.add_child(end)
		ends.append(end)
	var breathe := _tween()
	breathe.tween_interval(0.3)
	for n in 4:
		breathe.tween_property(bellows, "scale:x", 2.2, 0.28).set_trans(Tween.TRANS_SINE)
		breathe.parallel().tween_property(ends[0], "position:x", -0.62, 0.28).set_trans(Tween.TRANS_SINE)
		breathe.parallel().tween_property(ends[1], "position:x", 0.62, 0.28).set_trans(Tween.TRANS_SINE)
		breathe.tween_property(bellows, "scale:x", 1.0, 0.2).set_trans(Tween.TRANS_SINE)
		breathe.parallel().tween_property(ends[0], "position:x", -0.32, 0.2).set_trans(Tween.TRANS_SINE)
		breathe.parallel().tween_property(ends[1], "position:x", 0.32, 0.2).set_trans(Tween.TRANS_SINE)
	for k in 5:
		_after(0.4 + k * 0.4, func() -> void:
			_burst("note", _center + Vector3(randf_range(-1.2, 1.2), 2.2, -1.5 * b), 6, [Color("1d1a22"), Color("c8102e"), Color("e8c060")], 1.4, 0.5, 1.3, 0.24, 70.0))
	for i in _pieces.size():
		var piece: Piece3D = _pieces[i]
		var lead := i % 2 == 0
		var rig := piece.rig()
		var steps := _tween()
		steps.tween_interval(0.3)
		for n in 4:
			var dir := (1.0 if n % 2 == 0 else -1.0) * (1.0 if lead else -1.0)
			steps.tween_property(rig, "position:x", dir * 0.12, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			steps.parallel().tween_property(rig, "rotation:z", -dir * 0.12, 0.1)
			steps.tween_interval(0.24)
		steps.tween_property(rig, "position:x", 0.0, 0.1)
		steps.tween_property(rig, "rotation:z", 0.55 if lead else -0.55, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		steps.parallel().tween_property(rig, "position:y", 0.08 if lead else 0.0, 0.22)
		steps.tween_interval(0.4)
		steps.tween_property(rig, "rotation:z", 0.0, 0.25)
		steps.parallel().tween_property(rig, "position:y", 0.0, 0.25)
	_after(1.9, func() -> void:
		_burst("petal", _center + Vector3(0.0, 1.0, 0.0), 50, [Color("c8102e"), Color("e8243a"), Color("8a0a1e")], 2.6, -1.2, 1.2, 0.22))
	_rain("petal", 30, [Color("c8102e"), Color("e8243a"), Color("8a0a1e")], 2.2, 0.18, false, -0.9)


func _act_blue_ribbon() -> void:
	# A giant first-prize rosette spins down out of the sky behind the army: blue pleats round a gold
	# middle with a star, and two notched ribbon tails; the pieces hop under a shower of gold.
	var b := _back
	var parts := [
		PropKit.pt("f6c02a", ShapeKit.cylinder(0.28, 0.28, 0.08, 28), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0), 0.014),
		PropKit.pt("fbf8f0", ShapeKit.torus(0.2, 0.235, 28, 4), Vector3(0.0, 0.0, 0.045), Vector3(PI / 2.0, 0.0, 0.0), 0.0),
		PropKit.pt("2a5ad8", ShapeKit.prism(PackedVector2Array(FxSprites.star_points(Vector2.ZERO, 0.15, 0.45, 5).map(func(p: Vector2) -> Vector2: return Vector2(p.x, -p.y))), 0.03, 0.01), Vector3(0.0, 0.0, 0.06), Vector3.ZERO, 0.008),
	]
	for k in 18:
		var ang := TAU * k / 18.0
		parts.append(PropKit.pt("2a5ad8" if k % 2 == 0 else "3a74f0", ShapeKit.box(Vector3(0.2, 0.12, 0.05), 0.03, 0.008), Vector3(cos(ang), sin(ang), 0.0) * 0.36, Vector3(0.0, 0.0, ang), 0.012))
	for side: float in [-1.0, 1.0]:
		var tail := PackedVector2Array([Vector2(-0.1, 0.0), Vector2(0.1, 0.0), Vector2(0.12, -0.75), Vector2(0.0, -0.62), Vector2(-0.08, -0.75)])
		parts.append(PropKit.pt("2a5ad8", ShapeKit.prism(tail, 0.03, 0.008), Vector3(side * 0.14, -0.3, -0.03), Vector3(0.0, 0.0, side * 0.22), 0.012))
		parts.append(PropKit.pt("f6c02a", ShapeKit.box(Vector3(0.2, 0.03, 0.035), 0.01, 0.004), Vector3(side * 0.2, -0.62, -0.02), Vector3(0.0, 0.0, side * 0.22), 0.0))
	var rosette := _prop("finale_blue_ribbon", parts)
	var rest := _center + Vector3(0.0, 1.35, -1.3 * b)
	rosette.position = rest + Vector3(0.0, 3.0, 0.0)
	rosette.rotation.y = 0.0 if b > 0.0 else PI
	_grow(rosette, 0.0, 0.25, Vector3.ONE * 1.55)
	var drop := _tween()
	drop.tween_property(rosette, "position", rest, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	drop.parallel().tween_property(rosette, "rotation:y", rosette.rotation.y + TAU * 2.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	drop.tween_property(rosette, "rotation:z", 0.12, 0.3).set_trans(Tween.TRANS_SINE)
	drop.tween_property(rosette, "rotation:z", -0.1, 0.4).set_trans(Tween.TRANS_SINE)
	drop.tween_property(rosette, "rotation:z", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	_after(0.75, func() -> void:
		_burst("sparkle", rest, 40, [Color("fff2b0"), Color("f6c02a"), Color.WHITE], 3.0, -1.0, 1.1, 0.22)
		_burst("star", rest, 16, [Color("f6c02a"), Color("2a5ad8")], 2.4, -1.5, 1.0, 0.2))
	for piece: Piece3D in _pieces:
		_hop(piece, 0.8 + absf(piece.position.x) * 0.03, 0.45)
		_hop(piece, 1.5 + absf(piece.position.x) * 0.03, 0.35)
	_rain("square", 36, [Color("f6c02a"), Color("2a5ad8"), Color("d02a3a"), Color("fbf8f0")], 2.2, 0.15, false, -1.1)


func _act_autumn_whirl() -> void:
	# Maple leaves whirl up round the army in a spiral and swirl into the sky; the pieces twirl on
	# the spot and hop, and more leaves drift down after.
	var colours := ["e8402a", "f0782a", "f6b62a", "f09030"]
	for k in 18:
		var leaf := _prop("finale_maple_%s" % colours[k % colours.size()], [PropKit.pt(colours[k % colours.size()] + "|g0.7", ShapeKit.prism(WorldArenas.maple_leaf_outline(0.5, false), 0.03, 0.006), Vector3.ZERO, Vector3.ZERO, 0.006),
			PropKit.pt("6a3a1a", ShapeKit.cylinder(0.012, 0.012, 0.16, 4), Vector3(0.0, -0.3, 0.0), Vector3.ZERO, 0.0)])
		var phase := TAU * k / 18.0
		var radius := 2.4 + (k % 3) * 0.6
		var path := func(u: float) -> Vector3:
			var a := phase + u * TAU * 1.3
			return _center + Vector3(cos(a) * radius * (1.0 - u * 0.3), 0.3 + u * 3.6 + (k % 4) * 0.2, sin(a) * radius * 0.5 * (1.0 - u * 0.3))
		leaf.position = path.call(0.0)
		_grow(leaf, k * 0.03, 0.2, Vector3.ONE * 1.1)
		_fly(leaf, path, 0.05 + k * 0.03, 2.3)
		# Faced to the winner (lit side out), spinning flat like a falling leaf.
		leaf.rotation = Vector3(-0.6 * _back, 0.0 if _back > 0.0 else PI, 0.0)
		var spin := _tween()
		spin.tween_property(leaf, "rotation:z", TAU * (2.0 if k % 2 == 0 else -2.0), 2.4)
	for i in _pieces.size():
		var piece: Piece3D = _pieces[i]
		var rig := piece.rig()
		var twirl := _tween()
		twirl.tween_interval(0.3 + (i % 5) * 0.05)
		twirl.tween_property(rig, "rotation:y", TAU, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		twirl.tween_property(rig, "rotation:y", 0.0, 0.0)
		_hop(piece, 1.15 + (i % 5) * 0.05, 0.42)
	_after(1.4, func() -> void:
		_burst("leaf", _center + Vector3(0.0, 2.6, 0.0), 40, [Color("d8342a"), Color("f0702a"), Color("f6b62a")], 3.0, -1.0, 1.2, 0.24))
	_rain("leaf", 30, [Color("d8342a"), Color("f0702a"), Color("f6b62a")], 2.2, 0.2, false, -0.8)


func _act_steel_band() -> void:
	# A row of steel pans on stands pops up behind the army and plays a calypso run, each pan bouncing
	# as its notes fly; the pieces sway to the beat under bright confetti.
	var b := _back
	var colours := ["f0604a", "f8c830", "18a8b0", "a83ad8", "2a9a5a"]
	var pans: Array[Node3D] = []
	for k in 5:
		var parts := []
		for n in 3:
			var ang := TAU * n / 3.0 + PI / 2.0
			parts.append(PropKit.pt("2a2630", ShapeKit.cylinder(0.025, 0.025, 0.6, 5), Vector3(cos(ang) * 0.16, 0.3, sin(ang) * 0.16), Vector3(-sin(ang) * 0.15, 0, cos(ang) * 0.15), 0.008))
		parts.append(PropKit.pt(colours[k], ShapeKit.cylinder(0.34, 0.34, 0.24, 20), Vector3(0, 0.72, 0), Vector3(0.45, 0, 0), 0.014))
		parts.append(PropKit.pt("c8d0dc", ShapeKit.cylinder(0.32, 0.32, 0.03, 20), Vector3(0, 0.84, 0.055), Vector3(0.45, 0, 0), 0.0))
		parts.append(PropKit.pt("eef2f8", ShapeKit.torus(0.31, 0.36, 20, 4), Vector3(0, 0.84, 0.055), Vector3(0.45, 0, 0), 0.008))
		for n in 6:
			var ang := TAU * n / 6.0
			var dimple := Basis(Vector3.RIGHT, 0.45) * Vector3(cos(ang) * 0.2, 0.0, sin(ang) * 0.2)
			parts.append(PropKit.pt("7a8698", ShapeKit.sphere(0.065, 0.024, 8), Vector3(0, 0.855, 0.055) + dimple, Vector3(0.45, 0, 0), 0.006))
		var pan := _prop("finale_steel_pan_%d" % k, parts)
		_face(pan)
		pan.position = _center + Vector3(-3.2 + k * 1.6, 0.0, -1.6 * b)
		_grow(pan, 0.05 + k * 0.08, 0.3, Vector3.ONE * 1.45)
		pans.append(pan)
	var beat := 0.24
	for n in 8:
		var k: int = [0, 1, 2, 3, 4, 3, 2, 4][n]
		var pan: Node3D = pans[k]
		var when := 0.45 + n * beat
		_after(when, func() -> void:
			_burst("note", pan.position + Vector3(0.0, 1.2, 0.0), 5, [Color("1d1a22"), Color(colours[k]), Color("ffffff")], 1.6, 0.6, 1.1, 0.26, 60.0))
		var ring := _tween()
		ring.tween_interval(when)
		ring.tween_property(pan, "scale", Vector3(1.65, 1.25, 1.65), 0.06)
		ring.tween_property(pan, "scale", Vector3.ONE * 1.45, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for piece: Piece3D in _pieces:
		_sway(piece, 0.4 + absf(piece.position.x) * 0.02, 6, 0.32, 0.2, 0.1)
	_rain("square", 40, [Color("f0604a"), Color("f8c830"), Color("18a8b0"), Color("ff6aa0"), Color("2a9a5a")], 2.2, 0.15, false, -1.1)


func _act_kookaburra_call() -> void:
	# A gum branch rises behind the army with three kookaburras on it; they throw back their heads and
	# laugh in turn, the pieces hopping along with each laugh, gum leaves fluttering down.
	var b := _back
	var branch := _prop("finale_gum_branch", [
		PropKit.pt("e8e0d0", ShapeKit.cylinder(0.07, 0.09, 4.2, 8), Vector3.ZERO, Vector3(0.0, 0.0, PI / 2.0 - 0.05), 0.014),
		PropKit.pt("7a9a7a", ShapeKit.sphere(0.5, 0.35, 10), Vector3(-2.2, 0.25, 0.0), Vector3.ZERO, 0.012),
		PropKit.pt("8aa888", ShapeKit.sphere(0.42, 0.3, 10), Vector3(2.2, 0.2, 0.05), Vector3.ZERO, 0.012),
		PropKit.pt("6a8a6a", ShapeKit.sphere(0.32, 0.25, 10), Vector3(-1.9, 0.0, 0.25), Vector3.ZERO, 0.012),
	])
	branch.position = _center + Vector3(0.0, 1.0, -1.3 * b)
	_face(branch)
	_grow(branch, 0.0, 0.3, Vector3.ONE * 1.4)
	var birds: Array[Node3D] = []
	for k in 3:
		var body := _prop("finale_kookaburra", [
			PropKit.pt("f4ecdc", ShapeKit.sphere(0.16, 0.24, 12), Vector3(0.0, 0.14, 0.02), Vector3.ZERO, 0.012),
			PropKit.pt("8a6a4a", ShapeKit.sphere(0.15, 0.24, 12), Vector3(0.0, 0.15, -0.06), Vector3.ZERO, 0.012),
			PropKit.pt("3a7ab8", ShapeKit.box(Vector3(0.24, 0.08, 0.05), 0.02, 0.006), Vector3(0.0, 0.18, -0.12), Vector3.ZERO, 0.006),
			PropKit.pt("8a6a4a", ShapeKit.sphere(0.09, 0.24, 10), Vector3(0.13, 0.13, -0.01), Vector3(0.0, 0.0, 0.25), 0.01),
			PropKit.pt("8a6a4a", ShapeKit.sphere(0.09, 0.24, 10), Vector3(-0.13, 0.13, -0.01), Vector3(0.0, 0.0, -0.25), 0.01),
			PropKit.pt("3a7ab8", ShapeKit.sphere(0.045, 0.08, 8), Vector3(0.17, 0.2, 0.03), Vector3(0.0, 0.0, 0.25), 0.006),
			PropKit.pt("3a7ab8", ShapeKit.sphere(0.045, 0.08, 8), Vector3(-0.17, 0.2, 0.03), Vector3(0.0, 0.0, -0.25), 0.006),
			PropKit.pt("8a6a4a", ShapeKit.box(Vector3(0.08, 0.22, 0.04), 0.02, 0.006), Vector3(0.0, -0.02, -0.16), Vector3(0.5, 0.0, 0.0), 0.008),
		])
		body.position = _center + Vector3(-1.9 + k * 1.9, 1.14, -1.3 * b)
		_face(body)
		_grow(body, 0.1 + k * 0.08, 0.25, Vector3.ONE * 2.0)
		var head := PropKit.model("finale_kookaburra_head", [
			PropKit.pt("f4ecdc", ShapeKit.sphere(0.12, -1.0, 12), Vector3(0.0, 0.08, 0.0), Vector3.ZERO, 0.01),
			PropKit.pt("8a6a4a", ShapeKit.sphere(0.115, 0.1, 10), Vector3(0.0, 0.155, -0.01), Vector3.ZERO, 0.0),
			PropKit.pt("4a3020", ShapeKit.box(Vector3(0.27, 0.045, 0.06), 0.012, 0.004), Vector3(0.0, 0.1, 0.06), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.022, -1.0, 6), Vector3(0.06, 0.1, 0.1), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.022, -1.0, 6), Vector3(-0.06, 0.1, 0.1), Vector3.ZERO, 0.0),
			PropKit.pt("3a3438", ShapeKit.cone(0.045, 0.2, 8), Vector3(0.0, 0.05, 0.19), Vector3(PI / 2.0 - 0.1, 0.0, 0.0), 0.008),
			PropKit.pt("e8dcc0", ShapeKit.cone(0.035, 0.16, 8), Vector3(0.0, 0.0, 0.17), Vector3(PI / 2.0 + 0.25, 0.0, 0.0), 0.006),
		])
		head.position = Vector3(0.0, 0.3, 0.06)
		body.add_child(head)
		birds.append(head)
		for n in 3:
			var when := 0.55 + n * 0.55 + k * 0.15
			var laugh := _tween()
			laugh.tween_interval(when)
			for m in 3:
				laugh.tween_property(head, "rotation:x", -0.7, 0.08)
				laugh.tween_property(head, "rotation:x", -0.2, 0.08)
			laugh.tween_property(head, "rotation:x", 0.0, 0.1)
	for n in 3:
		_after(0.55 + n * 0.55, func() -> void:
			var word := _label("HA-HA-HA!", Color("fff2b0"), Color("4a3020"), 0.5)
			add_child(word)
			_face(word)
			word.position = _center + Vector3(-1.9 + n * 1.9, 2.35, -1.2 * b)
			_grow(word, 0.0, 0.14)
			var rise := _tween()
			rise.tween_property(word, "position:y", word.position.y + 0.4, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			rise.tween_property(word, "scale", Vector3.ONE * 0.01, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN))
		for piece: Piece3D in _pieces:
			_hop(piece, 0.6 + n * 0.55 + absf(piece.position.x) * 0.02, 0.32, 0.36)
	_rain("leaf", 34, [Color("7a9a7a"), Color("8aa888"), Color("c8a060")], 2.2, 0.18, false, -0.9)


func _act_geyser_burst() -> void:
	# Three geysers burst one after another from little sinter mounds just past the army: a jet of
	# water shoots up and falls back as spray; the pieces hop with every burst.
	var b := _back
	for k in 3:
		var at := _center + Vector3(-2.6 + k * 2.6, 0.0, -1.9 * b)
		var mound := _prop("finale_sinter_mound", [
			PropKit.pt("f2ece0", ShapeKit.cylinder(0.32, 0.5, 0.16, 14), Vector3(0.0, 0.08, 0.0), Vector3.ZERO, 0.012),
			PropKit.pt("e8a048", ShapeKit.cylinder(0.22, 0.34, 0.12, 12), Vector3(0.0, 0.22, 0.0), Vector3.ZERO, 0.01),
			PropKit.pt("4ac0c8", ShapeKit.cylinder(0.16, 0.16, 0.03, 12), Vector3(0.0, 0.285, 0.0), Vector3.ZERO, 0.0),
		])
		mound.position = at
		_grow(mound, 0.05 + k * 0.1, 0.25, Vector3.ONE * 1.3)
		var jet_parts := [
			PropKit.pt("a8dcf0|a0.85", ShapeKit.cylinder(0.26, 0.15, 1.0, 14), Vector3(0.0, 0.5, 0.0), Vector3.ZERO, 0.012),
			PropKit.pt("f4fbff|a0.9", ShapeKit.cylinder(0.15, 0.08, 0.95, 10), Vector3(0.03, 0.48, 0.04), Vector3.ZERO, 0.0),
		]
		for n in 8:
			var ang := TAU * n / 8.0
			jet_parts.append(PropKit.pt("f4fbff|a0.9" if n % 2 == 0 else "a8dcf0|a0.85", ShapeKit.sphere(0.13, 0.1, 8), Vector3(cos(ang) * 0.2, 1.0 - (n % 2) * 0.06, sin(ang) * 0.2), Vector3.ZERO, 0.008))
		var jet := _prop("finale_geyser_jet", jet_parts)
		jet.position = at + Vector3(0.0, 0.35, 0.0)
		jet.scale = Vector3(1.0, 0.01, 1.0)
		var when := 0.45 + k * 0.5
		var burst := _tween()
		burst.tween_interval(when)
		burst.tween_property(jet, "scale", Vector3(1.0, 2.6, 1.0), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		burst.tween_property(jet, "scale", Vector3(1.1, 2.3, 1.1), 0.25).set_trans(Tween.TRANS_SINE)
		burst.tween_property(jet, "scale", Vector3(1.0, 0.01, 1.0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_after(when + 0.2, func() -> void:
			_burst("dot", at + Vector3(0.0, 2.9, 0.0), 40, [Color("ffffff"), Color("cfe8f4"), Color("8ad0e8")], 2.4, -4.0, 1.1, 0.16)
			_burst("puff", at + Vector3(0.0, 0.6, 0.0), 8, [Color(1.0, 1.0, 1.0, 0.6), Color(0.9, 0.95, 1.0, 0.0)], 0.8, 0.6, 1.2, 0.35, 60.0))
		for piece: Piece3D in _pieces:
			_hop(piece, when + 0.15 + absf(piece.position.x - at.x) * 0.04, 0.32, 0.36)
	_rain("dot", 30, [Color("ffffff"), Color("cfe8f4"), Color("8ad0e8")], 2.2, 0.1, false, -2.2)


func _act_lei_shower() -> void:
	# Flower garlands float down from the sky and settle round the pieces one after another; the
	# pieces sway as theirs lands, and petals drift down.
	var looks := [["fbf6ee", "f8d040"], ["ff9ab0", "fbf6ee"], ["f8d040", "ff6a8a"], ["ff6a8a", "fbf6ee"]]
	for i in _pieces.size():
		var piece: Piece3D = _pieces[i]
		var look: Array = looks[i % looks.size()]
		var parts: Array = []
		for k in 12:
			var ang := TAU * k / 12.0
			parts.append(PropKit.pt(look[k % 2], ShapeKit.sphere(0.1, 0.065, 8), Vector3(cos(ang) * 0.42, 0.0, sin(ang) * 0.42), Vector3.ZERO, 0.008))
		for k in 4:
			var ang := TAU * k / 4.0 + 0.4
			parts.append(PropKit.pt("3a8a44", ShapeKit.sphere(0.07, 0.025, 6), Vector3(cos(ang) * 0.47, -0.02, sin(ang) * 0.47), Vector3(0, -ang, 0), 0.0))
		var lei := _prop("finale_lei_%d" % (i % looks.size()), parts)
		var rest := Vector3(piece.position.x, 0.34, piece.position.z)
		var top := rest + Vector3(randf_range(-0.4, 0.4), 3.2, randf_range(-0.3, 0.3))
		lei.position = top
		var when := 0.15 + float(i) * 1.6 / maxf(1.0, float(_pieces.size()))
		_grow(lei, when, 0.15)
		_fly(lei, func(u: float) -> Vector3: return top.lerp(rest, 1.0 - pow(1.0 - u, 2.0)) + Vector3(sin(u * TAU) * 0.15, 0.0, 0.0), when, 0.7)
		_sway(piece, when + 0.7, 3, 0.36, 0.16, 0.05)
	_rain("petal", 36, [Color("fbf6ee"), Color("ff9ab0"), Color("f8d040"), Color("ff6a8a")], 2.2, 0.18, false, -0.8)


func _act_lanterns_aglow() -> void:
	# A row of brass lanterns rises from just past the army, each lighting up in turn through its
	# coloured panes; little stars of light spill from their pierced domes and the pieces sway.
	var b := _back
	var panes := [["e8343a", "f0a830"], ["2aa86a", "2a6ad8"], ["f0a830", "e8343a"], ["2a6ad8", "2aa86a"], ["e8343a", "2aa86a"]]
	for k in 5:
		var look: Array = panes[k]
		var parts := [
			PropKit.pt("e0b040", ShapeKit.frustum(6, 0.16, 0.19, 0.06), Vector3(0, -0.03, 0), Vector3.ZERO, 0.012),
			PropKit.pt("ffd890|g1.8", ShapeKit.cylinder(0.12, 0.1, 0.4, 12), Vector3(0, 0.2, 0), Vector3.ZERO, 0.0),
			PropKit.pt("e0b040", ShapeKit.frustum(6, 0.2, 0.21, 0.05), Vector3(0, 0.42, 0), Vector3.ZERO, 0.012),
			PropKit.pt("e0b040", ShapeKit.lathe(PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.17, 0.12), Vector2(0.09, 0.24), Vector2(0.0, 0.3)]), 16), Vector3(0, 0.44, 0), Vector3.ZERO, 0.014),
			PropKit.pt("e0b040", ShapeKit.sphere(0.035, -1.0, 8), Vector3(0, 0.77, 0), Vector3.ZERO, 0.008),
			PropKit.pt("e0b040", ShapeKit.torus(0.03, 0.05, 12, 4), Vector3(0, 0.83, 0), Vector3(PI / 2.0, 0, 0), 0.006),
		]
		for n in 6:
			var ang := TAU * (n + 0.5) / 6.0
			parts.append(PropKit.pt("%s|g1.5" % look[n % 2], ShapeKit.box(Vector3(0.12, 0.36, 0.01), 0.01, 0.002), Vector3(cos(ang) * 0.15, 0.2, sin(ang) * 0.15), Vector3(0, -ang + PI / 2.0, 0), 0.0))
			parts.append(PropKit.pt("e0b040", ShapeKit.cylinder(0.012, 0.012, 0.42, 6), Vector3(cos(ang + PI / 6.0) * 0.17, 0.2, sin(ang + PI / 6.0) * 0.17), Vector3.ZERO, 0.006))
		for n in 8:
			var ang := TAU * n / 8.0
			parts.append(PropKit.pt("fff0c0|g2.0", ShapeKit.sphere(0.018, -1.0, 6), Vector3(cos(ang) * 0.15, 0.52, sin(ang) * 0.15), Vector3.ZERO, 0.0))
		var lantern := _prop("finale_brass_lantern_%d" % (k % 5), parts)
		var from := _center + Vector3(-3.2 + k * 1.6, 0.1, -1.9 * b)
		var to := from + Vector3(0.0, 1.2 + (k % 2) * 0.35, 0.0)
		lantern.position = from
		var when := 0.15 + k * 0.28
		_grow(lantern, when, 0.3, Vector3.ONE * 1.15)
		_fly(lantern, func(u: float) -> Vector3: return from.lerp(to, 1.0 - pow(1.0 - u, 2.0)), when, 0.9)
		var turn := _tween()
		turn.tween_interval(when)
		turn.tween_property(lantern, "rotation:y", PI / 3.0, 2.0)
		_after(when + 0.6, func() -> void:
			_burst("star", lantern.position + Vector3(0, 0.6, 0), 14, [Color("fff0c0"), Color("ffd060"), Color("ffffff")], 1.4, -0.6, 1.0, 0.16))
	for piece: Piece3D in _pieces:
		_sway(piece, 0.5 + absf(piece.position.x) * 0.03, 4, 0.45, 0.18, 0.08)
	_rain("star", 26, [Color("fff0c0"), Color("ffd060"), Color("e8343a"), Color("2aa86a")], 2.2, 0.12, false, -0.5)


## A galloping herd animal for the Great Migration, built nose along +z: a wildebeest (dark, bearded,
## curved horns) or a zebra (white with black rings).
func _herd_animal(zebra: bool) -> Node3D:
	var coat := "f8f6f0" if zebra else "5a5458"
	var parts := [
		PropKit.pt(coat, ShapeKit.capsule(0.12, 0.46, 12), Vector3(0, 0.42, 0.0), Vector3(PI / 2.0, 0, 0), 0.014),
		PropKit.pt(coat, ShapeKit.capsule(0.07, 0.24, 10), Vector3(0, 0.52, 0.22), Vector3(0.9, 0, 0), 0.012),
		PropKit.pt(coat, ShapeKit.capsule(0.06, 0.22, 10), Vector3(0, 0.52, 0.35), Vector3(1.9, 0, 0), 0.012),
		PropKit.pt("1e1c20", ShapeKit.sphere(0.055, 0.06, 8), Vector3(0, 0.46, 0.44), Vector3.ZERO, 0.008),
		PropKit.pt("1d1736", ShapeKit.sphere(0.014, -1.0, 6), Vector3(0.05, 0.56, 0.34), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.014, -1.0, 6), Vector3(-0.05, 0.56, 0.34), Vector3.ZERO, 0.0),
		PropKit.pt("1e1c20", ShapeKit.box(Vector3(0.03, 0.26, 0.08), 0.012, 0.004), Vector3(0, 0.575, 0.177), Vector3(0.9, 0, 0), 0.008),
		PropKit.pt("1e1c20", ShapeKit.cylinder(0.012, 0.012, 0.2, 5), Vector3(0, 0.42, -0.3), Vector3(-0.6, 0, 0), 0.006),
	]
	if zebra:
		for k in 6:
			var z := -0.17 + k * 0.07
			var f := sqrt(maxf(0.0, 1.0 - pow(z / 0.35, 2.0)))
			parts.append(PropKit.pt("1e1c20", ShapeKit.torus(0.115 * maxf(f, 0.6), 0.13 * maxf(f, 0.6), 14, 3), Vector3(0, 0.42, z), Vector3(PI / 2.0, 0, 0), 0.0))
	else:
		parts.append(PropKit.pt("2a2628", ShapeKit.box(Vector3(0.04, 0.12, 0.08), 0.015, 0.004), Vector3(0, 0.4, 0.36), Vector3(0.3, 0, 0), 0.006))
		for side: float in [-1.0, 1.0]:
			parts.append(PropKit.pt("d8d0c0", ShapeKit.capsule(0.012, 0.1, 6), Vector3(side * 0.06, 0.63, 0.3), Vector3(0.0, 0, side * 1.1), 0.005))
	for k in 4:
		var at := Vector3((k % 2 - 0.5) * 0.14, 0.17, (k / 2 - 0.5) * 0.36)
		parts.append(PropKit.pt(coat, ShapeKit.cylinder(0.025, 0.02, 0.32, 6), at, Vector3.ZERO, 0.008))
		parts.append(PropKit.pt("1e1c20", ShapeKit.cylinder(0.024, 0.026, 0.04, 6), at + Vector3(0, -0.15, 0), Vector3.ZERO, 0.004))
	return _prop("finale_herd_%s" % ("zebra" if zebra else "wildebeest"), parts)


func _act_great_migration() -> void:
	# A herd of wildebeest and zebras gallops across between the army and the middle of the board,
	# kicking up golden dust; each piece jumps as the herd passes it.
	var b := _back
	var dir := 1.0 if b > 0.0 else -1.0
	for k in 8:
		var animal := _herd_animal(k % 3 == 1)
		var lane := _center.z - (1.6 + (k % 3) * 0.45) * b
		var from := Vector3(-6.4 * dir - k * 0.9 * dir, 0.0, lane)
		var to := Vector3(6.6 * dir + (7 - k) * 0.3 * dir, 0.0, lane)
		animal.position = from
		animal.scale = Vector3.ONE * 1.15
		var when := 0.1 + k * 0.12
		var bob := randf() * TAU
		_fly(animal, func(u: float) -> Vector3: return from.lerp(to, u) + Vector3(0.0, absf(sin(u * 22.0 + bob)) * 0.12, 0.0), when, 2.2, true)
		_after(when + 0.4, func() -> void:
			_burst("puff", animal.position + Vector3(0.0, 0.1, 0.0), 6, [Color(0.86, 0.74, 0.46, 0.7), Color(0.9, 0.8, 0.55, 0.0)], 0.6, 0.3, 1.0, 0.4, 60.0))
		_after(when + 1.2, func() -> void:
			_burst("puff", animal.position + Vector3(0.0, 0.1, 0.0), 6, [Color(0.86, 0.74, 0.46, 0.7), Color(0.9, 0.8, 0.55, 0.0)], 0.6, 0.3, 1.0, 0.4, 60.0))
	for piece: Piece3D in _pieces:
		var pass_at := 0.4 + (piece.position.x * dir + 6.4) / 13.0 * 2.2
		_hop(piece, pass_at, 0.45)
	_rain("dot", 24, [Color("f0d070"), Color("d8b450"), Color("fff0b0")], 2.2, 0.1, false, -0.6)


func _act_drum_call() -> void:
	# Three talking drums rise just past the army, tilted up on their sides, and beat in turn: each
	# beat squeezes the drum and sends out a ring of sound and notes; the pieces dance to it.
	var b := _back
	for k in 3:
		var r := 0.22
		var length := 0.95
		var parts := [PropKit.pt("a8683a", ShapeKit.lathe(PackedVector2Array([Vector2(0.0, -length * 0.5), Vector2(r, -length * 0.5), Vector2(r * 0.86, -length * 0.3), Vector2(r * 0.55, 0.0), Vector2(r * 0.86, length * 0.3), Vector2(r, length * 0.5), Vector2(0.0, length * 0.5)]), 20), Vector3.ZERO, Vector3(0, 0, PI / 2.0), 0.014)]
		for side: float in [-1.0, 1.0]:
			parts.append(PropKit.pt("f0dcb0", ShapeKit.cylinder(r * 1.12, r * 1.12, 0.03, 20), Vector3(side * length * 0.5, 0, 0), Vector3(0, 0, PI / 2.0), 0.012))
			parts.append(PropKit.pt("6a3a1a", ShapeKit.torus(r * 1.04, r * 1.2, 20, 4), Vector3(side * (length * 0.5 - 0.01), 0, 0), Vector3(0, 0, PI / 2.0), 0.008))
		for n in 12:
			var ang := TAU * n / 12.0
			var p0 := Vector3(-length * 0.5 + 0.03, cos(ang) * r * 1.1, sin(ang) * r * 1.1)
			var p1 := Vector3(length * 0.5 - 0.03, cos(ang + 0.3) * r * 1.1, sin(ang + 0.3) * r * 1.1)
			var mid := (p0 + p1) * 0.5 * Vector3(1.0, 0.6, 0.6)
			for seg: Array in [[p0, mid], [mid, p1]]:
				var s0: Vector3 = seg[0]
				var s1: Vector3 = seg[1]
				var dir := (s1 - s0).normalized()
				var rot := Basis(Vector3.UP.cross(dir).normalized(), Vector3.UP.angle_to(dir)).get_euler() if Vector3.UP.cross(dir).length() > 0.001 else Vector3.ZERO
				parts.append(PropKit.pt("e8d8b8", ShapeKit.cylinder(0.008, 0.008, s0.distance_to(s1), 4), (s0 + s1) * 0.5, rot, 0.0))
		parts.append(PropKit.pt("c8302a", ShapeKit.torus(r * 0.56, r * 0.7, 16, 3), Vector3.ZERO, Vector3(0, 0, PI / 2.0), 0.0))
		var drum := _prop("finale_talking_drum", parts)
		var at := _center + Vector3(-2.6 + k * 2.6, 0.75, -2.0 * b)
		drum.position = at
		drum.rotation = Vector3(0.0, 0.3 * (k - 1), 0.4 * (1.0 if k % 2 == 0 else -1.0))
		_grow(drum, 0.1 + k * 0.12, 0.3, Vector3.ONE * 1.1)
		for n in 4:
			var when := 0.55 + n * 0.45 + k * 0.15
			var beat := _tween()
			beat.tween_interval(when)
			beat.tween_property(drum, "scale", Vector3(1.0, 1.25, 1.25) * 1.1, 0.07)
			beat.tween_property(drum, "scale", Vector3.ONE * 1.1, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_after(when, func() -> void:
				_burst("glow_ring", at, 1, [Color("fff2c0"), Color(1.0, 0.85, 0.5, 0.0)], 0.0, 0.0, 0.5, 1.4)
				_burst("note", at + Vector3(0, 0.3, 0), 5, [Color("f6c81e"), Color("e8ecf6"), Color("2e4aa0")], 1.4, 0.6, 1.1, 0.24, 50.0))
	for piece: Piece3D in _pieces:
		_sway(piece, 0.55 + absf(piece.position.x) * 0.03, 4, 0.45, 0.2, 0.1)
	_rain("square", 30, [Color("1e2a6a"), Color("e8ecf6"), Color("f6c81e"), Color("2a8a4a")], 2.2, 0.12, false, -0.9)


func _act_penguin_march() -> void:
	# Penguins waddle out in a line between the army and the middle of the board, stop and flap and
	# hop along with the pieces, then flop onto their bellies and slide off the far side in spray.
	var b := _back
	var dir := 1.0 if b > 0.0 else -1.0
	for k in 7:
		var parts := [
			PropKit.pt("1e1c22", ShapeKit.sphere(0.17, 0.46, 14), Vector3(0, 0.25, -0.02), Vector3.ZERO, 0.014),
			PropKit.pt("fbfaf6", ShapeKit.sphere(0.145, 0.4, 12), Vector3(0, 0.23, 0.04), Vector3.ZERO, 0.0),
			PropKit.pt("1e1c22", ShapeKit.torus(0.13, 0.155, 16, 3), Vector3(0, 0.33, 0.03), Vector3(-0.25, 0, 0), 0.0),
			PropKit.pt("1e1c22", ShapeKit.sphere(0.1, -1.0, 12), Vector3(0, 0.5, 0.0), Vector3.ZERO, 0.012),
			PropKit.pt("fbfaf6", ShapeKit.sphere(0.065, 0.09, 10), Vector3(0, 0.49, 0.05), Vector3.ZERO, 0.0),
			PropKit.pt("1e1c22", ShapeKit.cone(0.025, 0.1, 6), Vector3(0, 0.495, 0.13), Vector3(PI / 2.0, 0, 0), 0.008),
			PropKit.pt("f08aa0", ShapeKit.sphere(0.024, -1.0, 6), Vector3(0.05, 0.535, 0.07), Vector3.ZERO, 0.0),
			PropKit.pt("f08aa0", ShapeKit.sphere(0.024, -1.0, 6), Vector3(-0.05, 0.535, 0.07), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.014, -1.0, 6), Vector3(0.055, 0.53, 0.085), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.014, -1.0, 6), Vector3(-0.055, 0.53, 0.085), Vector3.ZERO, 0.0),
			PropKit.pt("2a2428", ShapeKit.box(Vector3(0.07, 0.025, 0.09), 0.01, 0.004), Vector3(0.06, 0.012, 0.05), Vector3.ZERO, 0.006),
			PropKit.pt("2a2428", ShapeKit.box(Vector3(0.07, 0.025, 0.09), 0.01, 0.004), Vector3(-0.06, 0.012, 0.05), Vector3.ZERO, 0.006),
		]
		var bird := _prop("finale_penguin", parts)
		var flippers: Array[Node3D] = []
		for side: float in [-1.0, 1.0]:
			var flip := PropKit.model("finale_penguin_flipper", [PropKit.pt("1e1c22", ShapeKit.box(Vector3(0.035, 0.22, 0.09), 0.015, 0.005), Vector3(0, -0.1, 0), Vector3.ZERO, 0.01)])
			flip.position = Vector3(side * 0.16, 0.36, 0.0)
			flip.rotation.z = side * 0.25
			bird.add_child(flip)
			flippers.append(flip)
		var lane := _center.z - 1.9 * b
		var stop := Vector3(-3.0 * dir + k * 1.0 * dir, 0.0, lane)
		var start := stop + Vector3(-6.5 * dir, 0.0, 0.0)
		var away := stop + Vector3(9.0 * dir, 0.0, 0.0)
		bird.position = start
		bird.rotation.y = PI / 2.0 * dir
		bird.scale = Vector3.ONE * 1.3
		var waddle := _tween()
		waddle.tween_method(func(u: float) -> void:
			if is_instance_valid(bird):
				bird.position = start.lerp(stop, u)
				bird.rotation.z = 0.18 * sin(u * 40.0), 0.0, 1.0, 1.0)
		waddle.tween_property(bird, "rotation:z", 0.0, 0.1)
		waddle.tween_property(bird, "rotation:y", 0.0 if b > 0.0 else PI, 0.15)
		waddle.tween_property(bird, "position:y", 0.3, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		waddle.tween_property(bird, "position:y", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		waddle.tween_property(bird, "rotation:y", PI / 2.0 * dir, 0.12)
		waddle.tween_property(bird, "rotation:x", PI / 2.0 - 0.2, 0.12)
		waddle.parallel().tween_property(bird, "position:y", 0.12, 0.12)
		waddle.tween_property(bird, "position", away + Vector3(0.0, 0.12, 0.0), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		for flip: Node3D in flippers:
			var flap := _tween()
			flap.tween_interval(1.15)
			for n in 4:
				flap.tween_property(flip, "rotation:z", flip.rotation.z * 3.2, 0.07)
				flap.tween_property(flip, "rotation:z", flip.rotation.z, 0.07)
		_after(1.75 + k * 0.02, func() -> void:
			_burst("dot", stop + Vector3(0.0, 0.15, 0.0), 10, [Color("ffffff"), Color("bfe8ff"), Color("8ad0f0")], 1.4, -3.0, 0.8, 0.12, 70.0))
	for piece: Piece3D in _pieces:
		_hop(piece, 1.15 + absf(piece.position.x) * 0.02, 0.35)
	_rain("petal", 26, [Color("f070a0"), Color("f6c0d0"), Color("fbfaf6")], 2.2, 0.16, false, -0.7)


func _act_highlife_jam() -> void:
	# A little band of instruments pops up just past the army and plays: a guitar strumming, a
	# trumpet tooting, conga drums bouncing and a beaded shaker rattling, notes bursting out of each;
	# the pieces dance and hop.
	var b := _back
	var gold := "f2c040"
	var band := [
		[PropKit.pt("c8843a", ShapeKit.sphere(0.22, 0.12, 16), Vector3(0, -0.12, 0), Vector3(PI / 2.0, 0, 0), 0.014),
			PropKit.pt("c8843a", ShapeKit.sphere(0.17, 0.11, 14), Vector3(0, 0.18, 0), Vector3(PI / 2.0, 0, 0), 0.014),
			PropKit.pt("2a1810", ShapeKit.cylinder(0.07, 0.07, 0.03, 14), Vector3(0, 0.02, 0.05), Vector3(PI / 2.0, 0, 0), 0.0),
			PropKit.pt("5a3420", ShapeKit.box(Vector3(0.07, 0.6, 0.04), 0.01, 0.004), Vector3(0, 0.55, 0.02), Vector3.ZERO, 0.01),
			PropKit.pt("5a3420", ShapeKit.box(Vector3(0.1, 0.14, 0.04), 0.02, 0.004), Vector3(0, 0.9, 0.02), Vector3.ZERO, 0.01)],
		[PropKit.pt(gold, ShapeKit.cylinder(0.03, 0.03, 0.6, 10), Vector3(0, 0, 0), Vector3(0, 0, PI / 2.0), 0.01),
			PropKit.pt(gold, ShapeKit.cylinder(0.04, 0.16, 0.24, 16), Vector3(0.38, 0, 0), Vector3(0, 0, -PI / 2.0), 0.012),
			PropKit.pt(gold, ShapeKit.cylinder(0.025, 0.025, 0.3, 8), Vector3(-0.05, -0.1, 0), Vector3(0, 0, PI / 2.0), 0.008),
			PropKit.pt(gold, ShapeKit.cylinder(0.02, 0.02, 0.12, 8), Vector3(-0.08, 0.08, 0), Vector3.ZERO, 0.008),
			PropKit.pt(gold, ShapeKit.cylinder(0.02, 0.02, 0.12, 8), Vector3(-0.02, 0.08, 0), Vector3.ZERO, 0.008),
			PropKit.pt(gold, ShapeKit.cylinder(0.02, 0.02, 0.12, 8), Vector3(0.04, 0.08, 0), Vector3.ZERO, 0.008)],
		[PropKit.pt("a8582a", ShapeKit.lathe(PackedVector2Array([Vector2(0.0, -0.35), Vector2(0.12, -0.35), Vector2(0.17, -0.05), Vector2(0.15, 0.3), Vector2(0.0, 0.3)]), 16), Vector3(-0.17, 0, 0), Vector3.ZERO, 0.014),
			PropKit.pt("f0dcb0", ShapeKit.cylinder(0.16, 0.16, 0.02, 16), Vector3(-0.17, 0.31, 0), Vector3.ZERO, 0.01),
			PropKit.pt("d8342a", ShapeKit.torus(0.13, 0.17, 16, 4), Vector3(-0.17, 0.0, 0), Vector3.ZERO, 0.0),
			PropKit.pt("8a4a24", ShapeKit.lathe(PackedVector2Array([Vector2(0.0, -0.3), Vector2(0.11, -0.3), Vector2(0.15, -0.05), Vector2(0.13, 0.25), Vector2(0.0, 0.25)]), 16), Vector3(0.16, -0.05, 0), Vector3.ZERO, 0.014),
			PropKit.pt("f0dcb0", ShapeKit.cylinder(0.14, 0.14, 0.02, 16), Vector3(0.16, 0.21, 0), Vector3.ZERO, 0.01),
			PropKit.pt("1a7a7a", ShapeKit.torus(0.11, 0.15, 16, 4), Vector3(0.16, -0.05, 0), Vector3.ZERO, 0.0)],
		[PropKit.pt("d8a848", ShapeKit.sphere(0.2, 0.24, 16), Vector3.ZERO, Vector3.ZERO, 0.014),
			PropKit.pt("d8a848", ShapeKit.cylinder(0.05, 0.07, 0.24, 10), Vector3(0, 0.22, 0), Vector3.ZERO, 0.012)],
	]
	for k in 12:
		var ang := TAU * k / 12.0
		(band[3] as Array).append(PropKit.pt(["d8342a", "1a7a7a", "fbfaf4"][k % 3], ShapeKit.sphere(0.03, -1.0, 6), Vector3(cos(ang) * 0.2, (k % 2) * 0.08 - 0.04, sin(ang) * 0.2), Vector3.ZERO, 0.004))
	for k in band.size():
		var node := _prop("finale_highlife_%d" % k, band[k])
		var at := _center + Vector3(-2.7 + k * 1.8, 0.65, -1.9 * b)
		node.position = at
		_face(node)
		node.rotation.z = [0.5, 0.15, 0.0, 0.0][k]
		_grow(node, 0.1 + k * 0.1, 0.3, Vector3.ONE * 1.15)
		var bop := _tween()
		bop.tween_interval(0.5 + k * 0.1)
		for n in 6:
			bop.tween_property(node, "position:y", at.y + 0.18, 0.15).set_trans(Tween.TRANS_SINE)
			bop.tween_property(node, "position:y", at.y, 0.15).set_trans(Tween.TRANS_SINE)
		for n in 3:
			_after(0.6 + n * 0.6 + k * 0.15, func() -> void:
				_burst("note", node.position + Vector3(0, 0.4, 0), 4, [Color("f2c040"), Color("fbfaf4"), Color("1a7a7a"), Color("d8342a")], 1.3, 0.5, 1.1, 0.24, 55.0))
	for piece: Piece3D in _pieces:
		_sway(piece, 0.5 + absf(piece.position.x) * 0.03, 3, 0.5, 0.2, 0.08)
		_hop(piece, 2.0 + absf(piece.position.x) * 0.02, 0.35)
	_rain("square", 30, [Color("f2c040"), Color("1a7a7a"), Color("d8342a"), Color("fbfaf4")], 2.2, 0.12, false, -0.9)


func _act_jebena_pour() -> void:
	# A big clay coffee pot rises past the army, swings along a row of little cups that pop up one by
	# one and pours a stream of coffee into each; sweet steam curls up and the pieces hop as their
	# cup fills.
	var b := _back
	var pot := _prop("finale_jebena", [
		PropKit.pt("2a2220", ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.28, 0.02), Vector2(0.38, 0.22), Vector2(0.3, 0.46), Vector2(0.1, 0.58), Vector2(0.09, 0.92), Vector2(0.13, 1.0), Vector2(0.0, 1.0)]), 18), Vector3.ZERO, Vector3.ZERO, 0.014),
		PropKit.pt("2a2220", ShapeKit.cylinder(0.035, 0.06, 0.4, 8), Vector3(0.38, 0.5, 0.0), Vector3(0, 0, -0.85), 0.01),
		PropKit.pt("2a2220", ShapeKit.torus(0.1, 0.15, 12, 6), Vector3(-0.3, 0.55, 0.0), Vector3(PI / 2.0, 0, 0), 0.01),
		PropKit.pt("c8a868", ShapeKit.cylinder(0.07, 0.09, 0.18, 10), Vector3(0, 1.08, 0), Vector3.ZERO, 0.01),
		PropKit.pt("a82a6a", ShapeKit.torus(0.3, 0.36, 18, 4), Vector3(0, 0.22, 0), Vector3.ZERO, 0.0),
	])
	var lane := _center.z - 1.8 * b
	var cups: Array[Vector3] = []
	for k in 6:
		var at := Vector3(-3.0 + k * 1.2, 0.0, lane)
		cups.append(at)
		var cup := _prop("finale_coffee_cup", [
			PropKit.pt("fbfaf4", ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.11, 0.18), Vector2(0.0, 0.18)]), 14), Vector3.ZERO, Vector3.ZERO, 0.01),
			PropKit.pt("2a6aa8" if k % 2 == 0 else "a82a6a", ShapeKit.torus(0.09, 0.105, 14, 4), Vector3(0, 0.1, 0), Vector3.ZERO, 0.0),
			PropKit.pt("4a2a18", ShapeKit.cylinder(0.098, 0.098, 0.01, 12), Vector3(0, 0.17, 0), Vector3.ZERO, 0.0),
		])
		cup.position = at
		_grow(cup, 0.2 + k * 0.08, 0.25, Vector3.ONE * 1.6)
	pot.position = cups[0] + Vector3(-1.2, 0.6, 0.0)
	_grow(pot, 0.05, 0.3, Vector3.ONE * 1.15)
	var stream := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.035
	tube.bottom_radius = 0.035
	tube.height = 1.0
	stream.mesh = tube
	var brew := StandardMaterial3D.new()
	brew.albedo_color = Color("4a2a18")
	brew.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stream.material_override = brew
	stream.visible = false
	add_child(stream)
	for k in cups.size():
		var cup_at: Vector3 = cups[k]
		var when := 0.6 + k * 0.32
		var spout := cup_at + Vector3(0.06, 0.57, 0.0)
		var move := _tween()
		move.tween_interval(when - 0.25)
		move.tween_property(pot, "position", cup_at + Vector3(-0.85, 0.6, 0.0), 0.22)
		move.parallel().tween_property(pot, "rotation:z", -0.9, 0.22)
		_after(when, func() -> void:
			stream.visible = true
			stream.position = cup_at + Vector3(0.06, 0.43, 0.0)
			stream.scale = Vector3(1.0, 0.28, 1.0)
			_burst("puff", cup_at + Vector3(0, 0.4, 0), 4, [Color(1.0, 1.0, 1.0, 0.6), Color(0.95, 0.92, 0.9, 0.0)], 0.5, 0.6, 1.2, 0.3, 30.0))
		_after(when + 0.24, func() -> void: stream.visible = false)
	_after(0.6 + cups.size() * 0.32, func() -> void:
		var back := _tween()
		back.tween_property(pot, "rotation:z", 0.0, 0.25))
	for piece: Piece3D in _pieces:
		var nearest := clampi(roundi((piece.position.x + 3.0) / 1.2), 0, 5)
		_hop(piece, 0.7 + nearest * 0.32, 0.4)
	_rain("dot", 22, [Color("fbf6e0"), Color("f6d040"), Color("fbfaf4")], 2.2, 0.12, false, -0.8)


func _act_lemur_sunbathe() -> void:
	# Ring-tailed lemurs pop up in a row just past the army and sit back with their arms spread to the
	# sun, tails curling up; golden rays and motes glow and the pieces sway.
	var b := _back
	for k in 5:
		var parts := [
			PropKit.pt("9a948e", ShapeKit.sphere(0.16, 0.34, 14), Vector3(0, 0.2, 0), Vector3(-0.2, 0, 0), 0.014),
			PropKit.pt("fbfaf6", ShapeKit.sphere(0.13, 0.28, 12), Vector3(0, 0.2, 0.05), Vector3(-0.2, 0, 0), 0.0),
			PropKit.pt("9a948e", ShapeKit.sphere(0.12, -1.0, 12), Vector3(0, 0.46, -0.02), Vector3.ZERO, 0.012),
			PropKit.pt("fbfaf6", ShapeKit.sphere(0.1, 0.1, 10), Vector3(0, 0.45, 0.04), Vector3.ZERO, 0.0),
			PropKit.pt("9a948e", ShapeKit.cone(0.05, 0.1, 8), Vector3(0, 0.44, 0.12), Vector3(PI / 2.0, 0, 0), 0.01),
			PropKit.pt("1e1c20", ShapeKit.sphere(0.022, -1.0, 6), Vector3(0, 0.44, 0.17), Vector3.ZERO, 0.0),
			PropKit.pt("1e1c20", ShapeKit.sphere(0.036, 0.04, 8), Vector3(0.045, 0.48, 0.07), Vector3.ZERO, 0.0),
			PropKit.pt("1e1c20", ShapeKit.sphere(0.036, 0.04, 8), Vector3(-0.045, 0.48, 0.07), Vector3.ZERO, 0.0),
			PropKit.pt("f6a020", ShapeKit.sphere(0.018, -1.0, 6), Vector3(0.045, 0.485, 0.095), Vector3.ZERO, 0.0),
			PropKit.pt("f6a020", ShapeKit.sphere(0.018, -1.0, 6), Vector3(-0.045, 0.485, 0.095), Vector3.ZERO, 0.0),
		]
		for side: float in [-1.0, 1.0]:
			parts.append(PropKit.pt("9a948e", ShapeKit.cone(0.045, 0.09, 6), Vector3(side * 0.09, 0.56, -0.03), Vector3(0, 0, -side * 0.4), 0.008))
			parts.append(PropKit.pt("9a948e", ShapeKit.capsule(0.03, 0.26, 8), Vector3(side * 0.22, 0.32, 0.02), Vector3(0, 0, side * 1.0), 0.01))
			parts.append(PropKit.pt("9a948e", ShapeKit.capsule(0.035, 0.2, 8), Vector3(side * 0.09, 0.04, 0.12), Vector3(PI / 2.0, side * 0.3, 0), 0.01))
		var prev := Vector3(0, 0.06, -0.15)
		for n in 12:
			var t := (n + 1) / 12.0
			var at := Vector3(0.1 * sin(t * PI), 0.06 + t * 0.7, -0.15 - sin(t * PI) * 0.2 + t * t * 0.1)
			var dir := at - prev
			parts.append(PropKit.pt("1e1c20" if n % 2 == 0 else "fbfaf6", ShapeKit.cylinder(0.045, 0.045, dir.length() + 0.01, 8), (prev + at) * 0.5, Vector3(atan2(dir.z, dir.y), 0, -atan2(dir.x, dir.y)), 0.01))
			prev = at
		var lemur := _prop("finale_lemur_%d" % (k % 2), parts)
		lemur.position = _center + Vector3(-3.0 + k * 1.5, 0.0, -1.9 * b)
		_face(lemur)
		_grow(lemur, 0.15 + k * 0.12, 0.3, Vector3.ONE * 1.25)
		var lean := _tween()
		lean.tween_interval(0.9 + k * 0.05)
		lean.tween_property(lemur, "rotation:x", -0.25 * b, 0.4).set_trans(Tween.TRANS_SINE)
	_after(0.8, func() -> void:
		var sun := _center + Vector3(0.0, 3.4, -3.0 * b)
		_burst("glow_ring", sun, 1, [Color("fff0b0"), Color(1.0, 0.75, 0.3, 0.0)], 0.0, 0.0, 1.6, 3.0)
		_burst("sparkle", sun, 30, [Color("ffd870"), Color("ffb850"), Color("fff0b0")], 2.4, -0.6, 1.4, 0.2))
	for piece: Piece3D in _pieces:
		_sway(piece, 0.9 + absf(piece.position.x) * 0.03, 3, 0.55, 0.16, 0.06)
	_rain("sparkle", 30, [Color("ffd870"), Color("ffb850"), Color("fff0b0")], 2.2, 0.14, false, -0.4)


func _act_dhow_regatta() -> void:
	# Dhows under full lateen sails race across in front of the army on a strip of sea, bobbing over
	# the waves with foam at their bows; the pieces hop as each one passes.
	var b := _back
	var dir := 1.0 if b > 0.0 else -1.0
	var sails := ["f2ead6", "e8d8b8", "f6e8c8"]
	for k in 3:
		var parts := [
			PropKit.pt("8a5a34", ShapeKit.prism(PackedVector2Array([Vector2(-0.55, 0.0), Vector2(0.45, 0.0), Vector2(0.72, 0.12), Vector2(0.78, 0.26), Vector2(0.6, 0.2), Vector2(-0.55, 0.2), Vector2(-0.62, 0.32), Vector2(-0.7, 0.32), Vector2(-0.66, 0.08)]), 0.3, 0.02), Vector3.ZERO, Vector3(0, -PI / 2.0, 0), 0.012),
			PropKit.pt("f2e6c8", ShapeKit.box(Vector3(0.31, 0.03, 1.2), 0.01, 0.004), Vector3(0, 0.17, 0.02), Vector3.ZERO, 0.0),
			PropKit.pt("6a4428", ShapeKit.cylinder(0.025, 0.03, 1.1, 6), Vector3(0, 0.75, 0.08), Vector3.ZERO, 0.008),
			PropKit.pt("6a4428", ShapeKit.cylinder(0.018, 0.018, 1.3, 6), Vector3(0, 1.0, 0.08), Vector3(-0.9, 0, 0), 0.006),
			PropKit.pt(sails[k], ShapeKit.prism(PackedVector2Array([Vector2(-0.5, 0.45), Vector2(0.5, 1.35), Vector2(0.4, 0.25)]), 0.02, 0.006), Vector3(0.03, 0.0, 0.0), Vector3(0, -PI / 2.0, 0), 0.01),
		]
		var boat := _prop("finale_dhow", parts)
		var lane := _center.z - (1.6 + k * 0.45) * b
		var from := Vector3(-7.0 * dir - k * 1.6 * dir, 0.0, lane)
		var to := Vector3(7.5 * dir - k * 0.6 * dir, 0.0, lane)
		boat.position = from
		boat.scale = Vector3.ONE * 1.1
		var when := 0.1 + k * 0.35
		var bob := randf() * TAU
		_fly(boat, func(u: float) -> Vector3: return from.lerp(to, u) + Vector3(0.0, 0.06 * sin(u * 30.0 + bob), 0.0), when, 2.0, true)
		for n in 4:
			_after(when + 0.3 + n * 0.4, func() -> void:
				_burst("dot", boat.position + Vector3(0.0, 0.08, 0.0), 8, [Color("ffffff"), Color("bfe8f0"), Color("2a9aa0")], 1.0, -3.0, 0.7, 0.12, 60.0))
	for piece: Piece3D in _pieces:
		var pass_at := 0.3 + (piece.position.x * dir + 7.0) / 14.5 * 2.0
		_hop(piece, pass_at, 0.4)
		_hop(piece, pass_at + 0.7, 0.3)
	_rain("sparkle", 24, [Color("f0d080"), Color("ffffff"), Color("2a9aa0")], 2.2, 0.12, false, -0.6)
