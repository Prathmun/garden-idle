import { test } from 'node:test';
import assert from 'node:assert/strict';
import { CONFIG } from '../js/config.js';
import { state } from '../js/state.js';
import { pickClickTarget, handleClick } from '../js/input.js';
import { Grass } from '../js/entities/Grass.js';
import { resetState, approx } from './helpers.js';

function sprout(x = 400, upgrades = {}) {
  resetState(upgrades);
  const g = new Grass(x, CONFIG.GROUND_Y + 30);
  g.growTime = 16000;
  g.growElapsed = 0;
  state.entities.grass.push(g);
  return g;
}

test('a fresh sprout is clickable', () => {
  sprout();
  assert.equal(pickClickTarget(400, CONFIG.GROUND_Y + 25).kind, 'grass');
});

test('a click takes 15% of the time left', () => {
  const g = sprout();
  handleClick(400, CONFIG.GROUND_Y + 25);
  assert.ok(approx(g.growElapsed, 2400));
  assert.equal(g.dead, false);
});

test('10 clicks leave about 3.1s of 16s, with no pollen dropped early', () => {
  const g = sprout();
  for (let i = 0; i < 10; i++) g.click();
  assert.ok(approx(g.growTime - g.growElapsed, 16000 * Math.pow(0.85, 10)));
  assert.equal(g.state, 'growing');
  assert.equal(state.entities.pollen.length, 0);
});

test('Green Thumb boosts grass too (+8% per level)', () => {
  const g = sprout(400, { growth_boost: 2 });
  g.click();
  assert.ok(approx(g.growElapsed, 16000 * 0.31));
});

test('mature grass still drops one pollen and is gone', () => {
  const g = sprout();
  g.growElapsed = g.growTime;
  g.update(0.016);
  assert.equal(g.state, 'mature');
  assert.equal(g.click(), true);
  assert.equal(g.dead, true);
  assert.equal(state.entities.pollen.length, 1);
});
