// Bundles the powerup glyphs (game-icons.net, CC BY 3.0) into core/powerups/powerup_glyphs.json
// and writes core/powerups/CREDITS.md. The game composes each glyph onto its own card at runtime
// (PowerupLibrary.icon), so only the glyph outlines are stored here.
//
//   node tools/powerups/bundle_icons.js

const fs = require("fs");
const path = require("path");

const ROOT = path.resolve(__dirname, "../..");
const VENDOR = path.join(__dirname, "vendor", "game-icons");

// powerup id -> "<author>/<glyph>" in the game-icons repository.
const GLYPHS = {
  time_extension: "lorc/sands-of-time",
  time_squeeze: "lorc/time-trap",
  spy_card: "delapouite/spy",
  insight: "lorc/crystal-ball",
  quick_step: "lorc/sprint",
  intel_leak: "delapouite/eye-target",
  recon_drone: "delapouite/delivery-drone",
  fortify: "lorc/bordered-shield",
  scout_report: "delapouite/binoculars",
  swap: "lorc/body-swapping",
  smoke_screen: "darkzaitzev/smoke-bomb",
  jammer: "delapouite/silenced",
  freeze: "lorc/frozen-orb",
  decoy: "lorc/scarecrow",
  chaos_order: "delapouite/rolling-dices",
  flag_hunter: "delapouite/flag-objective",
  double_march: "lorc/boot-prints",
  second_chance: "lorc/angel-wings",
  sabotage: "lorc/time-bomb",
  teleport: "lorc/teleport",
  mine_field: "lorc/land-mine",
  rally_cry: "delapouite/megaphone",
  reinforcement: "delapouite/team-upgrade",
  shuffle: "lorc/cycle",
  blitz: "lorc/heavy-lightning",
  time_steal: "delapouite/backward-time",
  sonar_ping: "lorc/radar-dish",
  spy_alarm: "delapouite/ringing-alarm",
  radar_sweep: "lorc/radar-sweep",
  code_breaker: "delapouite/dial-padlock",
  interrogation: "lorc/desk-lamp",
  retreat: "lorc/return-arrow",
  haste: "delapouite/running-shoe",
  roadblock: "delapouite/barrier",
  quicksand: "lorc/quicksand",
  counterspell: "lorc/magic-shield",
  trench: "skoll/trench-spade",
  ceasefire: "delapouite/truce",
  counter_intel: "lorc/burning-book",
  promotion: "skoll/rank-2",
  recall: "quoting/card-pickup",
  overclock: "delapouite/speedometer",
  fresh_clock: "lorc/stopwatch",
  hurry_up: "delapouite/alarm-clock",
  time_bank: "delapouite/piggy-bank",
  last_second: "lorc/empty-hourglass",
  eagle_eye: "delapouite/eagle-head",
  wiretap: "delapouite/headphones",
  heat_map: "delapouite/thermometer-hot",
  wargame: "sbed/duel",
  flag_sense: "delapouite/level-end-flag",
  census: "delapouite/tally-mark-5",
  satellite_scan: "delapouite/beam-satellite",
  lie_detector: "delapouite/nose-side",
  spy_catcher: "delapouite/bug-net",
  debrief: "delapouite/files",
  flank: "lorc/rapidshare-arrow",
  charge: "delapouite/charging-bull",
  leapfrog: "delapouite/leapfrog",
  formation: "lorc/rally-the-troops",
  tornado: "lorc/tornado",
  wildcard: "delapouite/card-joker",
  coin_flip: "caro-asercion/coinflip",
  morale_boost: "delapouite/drum",
  earthquake: "lorc/earth-crack",
  rewind: "delapouite/fast-backward-button",
  booby_trap: "lorc/gift-trap",
  overwatch: "delapouite/watchtower",
  barbed_wire: "lorc/barbed-wire",
  flood: "delapouite/flood",
  tripwire: "lorc/tripwire",
  mine_cluster: "skoll/minefield",
  mutiny: "delapouite/pirate-flag",
  radio_silence: "delapouite/pocket-radio",
  decoy_flag: "delapouite/tower-flag",
  shell_game: "lorc/triple-shells",
  camouflage: "delapouite/berry-bush",
  bunker: "quoting/bunker",
  field_medic: "sbed/medical-pack",
  commission: "skoll/rank-3",
  supply_drop: "delapouite/cargo-crate",
  time_loan: "delapouite/two-coins",
  second_wind: "lorc/whirlwind",
  hunch: "seregacthtuf/thought-bubble",
  sleeper_agent: "delapouite/night-sleep",
  spy_network: "delapouite/mesh-network",
  underdog: "delapouite/sniffing-dog",
  static: "lorc/static-waves",
  flag_sprint: "delapouite/checkered-flag",
  colonels_command: "lorc/pointing",
  echo: "lorc/echo-ripples",
  last_stand: "lorc/cracked-shield",
  switcheroo: "lorc/back-forth",
  rapid_fire: "lorc/bullets",
  copycat: "lorc/mirror-mirror",
  gambit: "skoll/chess-pawn",
  card_swap: "delapouite/card-exchange",
  spring_trap: "delapouite/bouncing-spring",
  red_tape: "delapouite/crime-scene-tape",
  bluff: "delapouite/carnival-mask",
  blizzard: "lorc/snowing",
  vengeance: "lorc/shield-reflect",
  pickpocket: "darkzaitzev/robber-hand",
  generals_presence: "lorc/aura",
  shield_wall: "delapouite/roman-shield",
  hold_the_line: "delapouite/palisade",
  high_ground: "delapouite/hill-conquest",
  cleanse: "delapouite/soap",
  demolition: "delapouite/dynamite",
  minesweeper: "delapouite/metal-detector",
  mulligan: "faithtoken/card-random",
  rally_the_fallen: "delapouite/uprising",
  dispel: "lorc/broken-tablet",
};

const AUTHORS = {
  lorc: "Lorc", delapouite: "Delapouite", darkzaitzev: "DarkZaitzev", "caro-asercion": "Caro Asercion",
  faithtoken: "Faithtoken", quoting: "Quoting", sbed: "Sbed", seregacthtuf: "SeregaCthtuf", skoll: "Skoll",
};

const bundle = {};
for (const [id, source] of Object.entries(GLYPHS)) {
  const svg = fs.readFileSync(path.join(VENDOR, source + ".svg"), "utf8");
  // Every <path d="..."> except the black 512x512 background square.
  const paths = [...svg.matchAll(/<path\b[^>]*\sd="([^"]+)"/g)]
    .map((m) => m[1])
    .filter((d) => !/^M0 0h512v512H0z$/i.test(d.trim()));
  if (paths.length === 0) throw new Error(`No glyph paths in ${source}`);
  bundle[id] = { source, paths };
}

const outDir = path.join(ROOT, "core", "powerups");
fs.writeFileSync(path.join(outDir, "powerup_glyphs.json"), JSON.stringify(bundle));

const lines = [
  "# Powerup glyph credits",
  "",
  "The powerup icons are composed at runtime (card, colours, outline) around glyphs from",
  "[game-icons.net](https://game-icons.net), licensed under",
  "[Creative Commons Attribution 3.0](https://creativecommons.org/licenses/by/3.0/).",
  "Sources are vendored unmodified in `tools/powerups/vendor/game-icons/`.",
  "",
  "| Powerup | Glyph | Author |",
  "| --- | --- | --- |",
];
for (const [id, { source }] of Object.entries(bundle)) {
  const [author, name] = source.split("/");
  lines.push(`| ${id} | [${name}](https://game-icons.net/1x1/${author}/${name}.html) | ${AUTHORS[author] || author} |`);
}
fs.writeFileSync(path.join(outDir, "CREDITS.md"), lines.join("\n") + "\n");
console.log(`Bundled ${Object.keys(bundle).length} glyphs.`);
