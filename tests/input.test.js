import { test } from 'node:test';
import assert from 'node:assert/strict';
import { CONFIG } from '../js/config.js';
import { state } from '../js/state.js';
import { pickClickTarget, handleClick } from '../js/input.js';
import { Flower } from '../js/entities/Flower.js';
import { Pollen } from '../js/entities/Pollen.js';
import { resetState } from './helpers.js';

// A mature flower with falling pollen right over its head
function flowerWithPollen() {
  resetState();
  const f = new Flower(500, CONFIG.GROUND_Y + 30, 4);
  f.state = 'mature';
  f.petals = 4;
  state.entities.flowers.push(f);
  const p = new Pollen(f.headX + 3, f.headY + 3, 'test');
  p.state = 'falling';
  state.entities.pollen.push(p);
  return { f, p, x: f.headX + 3, y: f.headY + 3 };
}

test('petals win over the pollen behind them', () => {
  const { x, y } = flowerWithPollen();
  assert.equal(pickClickTarget(x, y).kind, 'petals');
});

test('with no petals left, the click goes to the pollen', () => {
  const { f, x, y } = flowerWithPollen();
  f.petals = 0;
  assert.equal(pickClickTarget(x, y).kind, 'pollen');
});

test('an AFID on the flower is hit before the petals', () => {
  const { x, y } = flowerWithPollen();
  state.entities.afids.push({ squished: false, hitTest: () => true });
  assert.equal(pickClickTarget(x, y).kind, 'afid');
});

test('clicking drops a petal and leaves the pollen falling', () => {
  const { f, p, x, y } = flowerWithPollen();
  handleClick(x, y);
  assert.equal(f.petals, 3);
  assert.equal(p.state, 'falling');
});

test('empty sky is a planting click; bare ground is nothing', () => {
  resetState();
  assert.equal(pickClickTarget(900, 100).kind, 'sky');
  assert.equal(pickClickTarget(900, CONFIG.GROUND_Y + 50), null);
});
