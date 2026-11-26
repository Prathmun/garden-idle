// Shared setup for the headless tests. The game logic modules don't touch the DOM
// when imported, so they run in plain Node: `npm test` (or `node --test tests/`).
import { CONFIG } from '../js/config.js';
import { state } from '../js/state.js';
import { effects } from '../js/effects.js';
import { Pollen } from '../js/entities/Pollen.js';

// The economy logs every earn/spend to the console; keep test output readable.
console.log = () => {};

export function resetState(upgrades = {}) {
  for (const k of Object.keys(state.entities)) state.entities[k] = [];
  state.pollenBank = 0;
  state.totalPollenEarned = 0;
  state.shopRevealed = true; // skip the shop-reveal callback, which needs the DOM
  state.upgrades = { ...upgrades };
  state.prestige = 0;
  effects.length = 0;
}

// A grounded pollen grain on the field at x
export function groundPollen(x, y = CONFIG.GROUND_Y + 20) {
  const p = new Pollen(x, y, 'test');
  p.state = 'grounded';
  p.y = y;
  p.targetY = y;
  state.entities.pollen.push(p);
  return p;
}

export function approx(a, b, eps = 1e-9) {
  return Math.abs(a - b) < eps;
}
