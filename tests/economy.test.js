import { test } from 'node:test';
import assert from 'node:assert/strict';
import { state } from '../js/state.js';
import { roundPollen, formatPollen, addPollen, spendPollen, UPGRADES, getUpgradeCost, getSnailStepValue } from '../js/economy.js';
import { resetState, approx } from './helpers.js';

const upgrade = id => UPGRADES.find(u => u.id === id);

test('pollen rounds to nearest tenth, never down', () => {
  assert.equal(roundPollen(3 * 1.4), 4.2); // 3 * 1.4 is 4.1999999 in floats
  assert.equal(roundPollen(0.1 + 0.2), 0.3);
});

test('bank never accumulates float drift', () => {
  resetState();
  for (let i = 0; i < 1000; i++) addPollen(0.1, 'test');
  assert.equal(state.pollenBank, 100);
  assert.equal(state.totalPollenEarned, 100);
});

test('affordability works at the decimal edge', () => {
  resetState();
  state.pollenBank = 149.8;
  assert.equal(spendPollen(150, 'test'), false);
  state.pollenBank = 149.9;
  addPollen(0.1, 'test');
  assert.equal(spendPollen(150, 'test'), true);
  assert.equal(state.pollenBank, 0);
});

test('box display: whole numbers plain, decimals to one place', () => {
  assert.equal(formatPollen(47), '47');
  assert.equal(formatPollen(47.6), '47.6');
  assert.equal(formatPollen(0.1 + 0.2), '0.3');
});

test('Homesick Heart: 4 levels costing 150 / 390 / 1015 / 2637', () => {
  const hh = upgrade('snail_range');
  assert.equal(hh.maxLevel, 4);
  const costs = [0, 1, 2, 3].map(lvl => { resetState({ snail: 1, snail_range: lvl }); return getUpgradeCost(hh); });
  assert.deepEqual(costs, [150, 390, 1015, 2637]);
});

test('Homesick Heart text shows range and top bonus per level', () => {
  resetState({ snail: 1 });
  const hh = upgrade('snail_range');
  assert.deepEqual([1, 2, 3, 4].map(l => hh.effect(l)), [
    '40% of the garden · up to ×1.2',
    '60% of the garden · up to ×1.4',
    '80% of the garden · up to ×1.6',
    '100% of the garden · up to ×1.8',
  ]);
});

test('Homecoming Pride: costs 60 ×1.8 and text matches the code', () => {
  const pr = upgrade('snail_charge_value');
  const costs = [0, 1, 2, 3].map(lvl => { resetState({ snail: 1, snail_range: 1, snail_charge_value: lvl }); return getUpgradeCost(pr); });
  assert.deepEqual(costs, [60, 108, 195, 350]);
  assert.equal(`${pr.desc} — ${pr.effect(1)}`, '+0.1× per band he crosses — each band +0.3× (was +0.2×)');
  resetState({ snail: 1, snail_range: 1, snail_charge_value: 1 });
  assert.ok(approx(getSnailStepValue(), 0.3));
});
