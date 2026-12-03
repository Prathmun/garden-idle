// Writes godot/tests/upgrades_expected.json from the JS game: each upgrade's
// name, requirement, max level, and its cost and shop line at levels 0..10.
// The Godot tests compare against it. Run from the repo root:
//   node godot/tools/dump_upgrades.mjs
import { writeFileSync } from 'node:fs';
import { state } from '../../js/state.js';
import { UPGRADES, getUpgradeCost, getPrestigeCost } from '../../js/economy.js';

console.log = () => {}; // the economy logs every change

const out = { order: UPGRADES.map(u => u.id), upgrades: {}, prestigeCosts: [] };
for (const u of UPGRADES) {
  const levels = [];
  for (let lvl = 0; lvl <= 10; lvl++) {
    // the snail's range text reads his range level, so he's always hired
    state.upgrades = { snail: 1 };
    state.upgrades[u.id] = lvl;
    levels.push({ cost: getUpgradeCost(u), line: `${u.desc} — ${u.effect(lvl + 1)}` });
  }
  out.upgrades[u.id] = { name: u.name, requires: u.requires || '', maxLevel: u.maxLevel ?? -1, levels };
}
state.upgrades = {};
for (let n = 0; n < 5; n++) { state.prestige = n; out.prestigeCosts.push(getPrestigeCost()); }
state.prestige = 0;

const path = new URL('../tests/upgrades_expected.json', import.meta.url);
writeFileSync(path, JSON.stringify(out, null, 1) + '\n');
process.stderr.write(`wrote ${out.order.length} upgrades\n`);
