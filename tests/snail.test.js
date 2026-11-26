import { test } from 'node:test';
import assert from 'node:assert/strict';
import { CONFIG } from '../js/config.js';
import { state } from '../js/state.js';
import { effects, critScale } from '../js/effects.js';
import { Snail, SNAIL_BAND, SNAIL_BOX_CX, SNAIL_HOME_X, snailFetchRange } from '../js/entities/Snail.js';
import { resetState, groundPollen } from './helpers.js';

function snailAt(x = SNAIL_HOME_X) {
  const s = new Snail(x);
  state.entities.snails.push(s);
  return s;
}

// Which pollen x (if any) the snail picks at a given Homesick Heart level
function targetFor(level, xs) {
  resetState({ snail: 1, snail_range: level });
  const s = snailAt();
  xs.forEach(x => groundPollen(x));
  s.findPollen();
  return s.target ? Math.round(s.target.x) : null;
}

// Deposit a pack after a trip that reached `bands` band lines
function deposit(level, pack, bands, pride = 0) {
  resetState({ snail: 1, snail_range: level, snail_charge_value: pride });
  const s = snailAt();
  for (let i = 0; i < pack; i++) {
    const p = groundPollen(100);
    p.state = 'carried';
    p.carriedBy = s;
  }
  s.carrying = pack;
  s.peak = bands * SNAIL_BAND + 1;
  s.deposit();
  return { bank: state.pollenBank, fx: effects.map(f => ({ text: f.text, bands: f.bands })) };
}

test('starting range ends one band from the box (x 230)', () => {
  assert.equal(SNAIL_BOX_CX + snailFetchRange(0), 230);
  assert.equal(targetFor(0, [220]), 220);
  assert.equal(targetFor(0, [240]), null);
});

test('each Homesick Heart level adds one band of range', () => {
  assert.equal(targetFor(1, [400]), 400);
  assert.equal(targetFor(1, [410]), null);
  assert.equal(targetFor(3, [740]), 740);
  assert.equal(targetFor(3, [750]), null);
});

test('level 4 reaches the true edge, and old level-5 saves keep full range', () => {
  assert.equal(snailFetchRange(4), Infinity);
  assert.equal(targetFor(4, [955]), 955);
  assert.equal(targetFor(5, [955]), 955);
});

test('he spawns at his house beside the box', () => {
  resetState({ snail: 1 });
  const s = snailAt();
  assert.equal(s.x, CONFIG.BOX_X + CONFIG.BOX_W + CONFIG.SNAIL_HOME_OFFSET);
});

test('with nothing in range he walks home and waits there', () => {
  resetState({ snail: 1, snail_range: 0 });
  const s = snailAt(480);
  groundPollen(600); // out of range at level 0
  for (let i = 0; i < 600; i++) s.update(1 / 30); // 20 simulated seconds
  assert.ok(Math.abs(s.x - SNAIL_HOME_X) <= 3, `ended at x ${s.x}`);
  assert.equal(s.state, 'idle');
});

test('deposits pay pack × multiplier to one decimal', () => {
  assert.equal(deposit(2, 3, 2).bank, 4.2); // ×1.4
  assert.equal(deposit(1, 1, 1).bank, 1.2); // ×1.2, used to round down to 1
  assert.equal(deposit(0, 3, 0).bank, 3);   // ×1
});

test('charge caps at the Homesick Heart level (top bonus ×1.8)', () => {
  const d = deposit(4, 3, 5);
  assert.equal(d.bank, 5.4);
  assert.equal(d.fx[0].text, '+2.4 ×1.8');
});

test('turn-in crit shows gain and multiplier, sized by bands crossed', () => {
  assert.deepEqual(deposit(2, 3, 2).fx, [{ text: '+1.2 ×1.4', bands: 2 }]);
  assert.deepEqual(deposit(1, 1, 1).fx, [{ text: '+0.2 ×1.2', bands: 1 }]);
  assert.deepEqual(deposit(4, 3, 3).fx, [{ text: '+1.8 ×1.6', bands: 3 }]);
});

test('a ×1 deposit plays no crit', () => {
  assert.deepEqual(deposit(0, 3, 0).fx, []);
});

test('crit grows with bands crossed', () => {
  const sizes = [1, 2, 3, 4].map(critScale);
  for (let i = 1; i < sizes.length; i++) {
    assert.ok(sizes[i].sparks > sizes[i - 1].sparks);
    assert.ok(sizes[i].ring > sizes[i - 1].ring);
    assert.ok(sizes[i].font > sizes[i - 1].font);
  }
});

test('full trip: fetch in range, cross a band, deposit with bonus, go home', () => {
  resetState({ snail: 1, snail_range: 1, snail_capacity: 2 }); // pack of 3
  const s = snailAt();
  [300, 320, 340, 500].forEach(x => groundPollen(x)); // 500 is out of range at level 1
  const seen = [];
  for (let t = 0; t < 120; t += 1 / 30) {
    for (const p of state.entities.pollen) p.update(1 / 30);
    s.update(1 / 30);
    state.entities.pollen = state.entities.pollen.filter(p => !p.dead);
    if (effects.length) { seen.push(...effects.map(f => f.text)); effects.length = 0; }
  }
  assert.equal(state.pollenBank, 3.6);
  assert.deepEqual(seen, ['+0.6 ×1.2']);
  assert.deepEqual(state.entities.pollen.map(p => Math.round(p.x)), [500]);
  assert.ok(Math.abs(s.x - SNAIL_HOME_X) <= 3);
});
