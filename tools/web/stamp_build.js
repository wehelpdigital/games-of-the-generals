// Stamps a web export with a build version, so browsers and the CDN fetch the new engine files
// after a deploy (see BUILD_STAMP in web/shell.src.html), and hooks the engine's input mapping for
// the shell's turned stage. Run it after every export:
//   node tools/web/stamp_build.js ../games-of-the-generals-web/public/play
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const dir = process.argv[2];
if (!dir) {
  console.error('usage: node tools/web/stamp_build.js <export dir containing index.html>');
  process.exit(1);
}
// The shell turns the game sideways on phones held upright (layoutStage in web/shell.src.html), so
// the engine's input code must ask the shell where a touch or click lands on the canvas: give its
// computePosition a hook (window.salpakanMapPoint) before anything else. Safe to run twice.
const jsPath = path.join(dir, 'index.js');
const engineJs = fs.readFileSync(jsPath, 'utf8');
const plain = 'computePosition:function(evt,rect){const canvas=GodotConfig.canvas;';
const hooked = plain + 'if(window.salpakanMapPoint){const p=window.salpakanMapPoint(evt.clientX,evt.clientY);if(p){return p}}';
if (engineJs.includes(hooked)) {
  // Already hooked.
} else if (engineJs.includes(plain)) {
  fs.writeFileSync(jsPath, engineJs.replace(plain, hooked));
  console.log('hooked input mapping in index.js');
} else {
  console.error('index.js: computePosition not found (engine changed?); turned phones would map touches wrongly.');
  process.exit(1);
}

const hash = crypto.createHash('sha256');
for (const file of ['index.pck', 'index.wasm', 'index.js']) {
  hash.update(fs.readFileSync(path.join(dir, file)));
}
const stamp = hash.digest('hex').slice(0, 16);
const htmlPath = path.join(dir, 'index.html');
const html = fs.readFileSync(htmlPath, 'utf8');
if (!html.includes("'__SALPAKAN_BUILD__'")) {
  console.error('index.html has no BUILD_STAMP placeholder (already stamped, or an old shell).');
  process.exit(1);
}
// Every placeholder: BUILD_STAMP, and the build the page tells /api/play-gate (an outdated page is
// sent to the latest build from there, even a copy a browser kept from before it knew how).
fs.writeFileSync(htmlPath, html.split("'__SALPAKAN_BUILD__'").join(`'${stamp}'`));
console.log(`stamped ${htmlPath} with build ${stamp}`);
