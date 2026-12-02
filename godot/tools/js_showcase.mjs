// ═══════════════════════════════════════════════════════════════
// JS SHOWCASE — draws the fixed scene in showcase.json with the original JS
// game's own render code, for side-by-side comparison with the Godot port.
// Needs a canvas for Node: install @napi-rs/canvas somewhere and point
// NAPI_CANVAS at its folder, e.g.
//   NAPI_CANVAS=/path/to/node_modules/@napi-rs/canvas/index.js \
//     node godot/tools/js_showcase.mjs out-field.png out-ambassador.png
// ═══════════════════════════════════════════════════════════════
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
import { createRequire } from 'node:module';

const here = dirname(fileURLToPath(import.meta.url));
const require = createRequire(import.meta.url);
const { createCanvas } = require(process.env.NAPI_CANVAS || '@napi-rs/canvas');

const [fieldOut = 'js-field.png', ambOut = 'js-ambassador.png'] = process.argv.slice(2);

// The shop draws the ambassador into a page canvas; give it one
const ambCanvas = createCanvas(160, 110);
globalThis.document = { getElementById: id => (id === 'ambassador-canvas' ? ambCanvas : null) };

const js = p => join(here, '..', '..', 'js', p);
const { state, dirtRocks } = await import(js('state.js'));
const { render } = await import(js('renderer.js'));
const { effects } = await import(js('effects.js'));
const { drawAmbassador } = await import(js('shop.js'));
const { Flower } = await import(js('entities/Flower.js'));
const { Grass } = await import(js('entities/Grass.js'));
const { Pollen } = await import(js('entities/Pollen.js'));
const { Seed } = await import(js('entities/Seed.js'));
const { Snail } = await import(js('entities/Snail.js'));
const { Afid } = await import(js('entities/Afid.js'));
const { DungBeetle } = await import(js('entities/DungBeetle.js'));
const { Cloud } = await import(js('entities/Cloud.js'));

const scene = JSON.parse(readFileSync(join(here, 'showcase.json'), 'utf8'));
Object.assign(state, scene.state);
state.time = scene.time;

dirtRocks.length = 0;
for (const r of scene.rocks) {
  dirtRocks.push({ x: r.x, y: r.y, color: `rgba(${r.color.join(',')})`, verts: r.verts.map(([dx, dy]) => ({ dx, dy })) });
}

const make = (list, build) => list.map(p => Object.assign(build(p), p));
state.ambientClouds = make(scene.clouds, () => new Cloud());
state.entities.flowers = make(scene.flowers, p => new Flower(p.x, p.y, p.petals));
for (const f of state.entities.flowers) f.petalColor = `hsl(${f.hue}, ${f.sat}%, ${f.lit}%)`;
state.entities.grass = make(scene.grass, p => new Grass(p.x, p.y));
state.entities.pollen = make(scene.pollen, p => new Pollen(p.x, p.y, 'showcase'));
state.entities.seeds = make(scene.seeds, p => new Seed(p.x, p.y));
state.entities.snails = make(scene.snails, p => new Snail(p.x));
state.entities.afids = make(scene.afids, () => new Afid());
state.entities.beetles = make(scene.beetles, p => new DungBeetle(p.x));
effects.length = 0;
effects.push(...scene.effects);

const canvas = createCanvas(960, 640);
render(canvas.getContext('2d'));
writeFileSync(fieldOut, canvas.toBuffer('image/png'));
drawAmbassador();
writeFileSync(ambOut, ambCanvas.toBuffer('image/png'));
console.log('saved', fieldOut, ambOut);
