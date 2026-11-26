import { CONFIG } from './config.js';
import { state } from './state.js';
import { pointInCircle } from './utils.js';
import { spendPollen, getUpgradeLevel } from './economy.js';
import { Seed } from './entities/Seed.js';

// ═══════════════════════════════════════════════════════════════
// INPUT HANDLING — Click Priority Stack
// ═══════════════════════════════════════════════════════════════

let canvas;

function getCanvasCoords(e) {
  const rect = canvas.getBoundingClientRect();
  return {
    x: (e.clientX - rect.left) * (CONFIG.CANVAS_W / rect.width),
    y: (e.clientY - rect.top) * (CONFIG.CANVAS_H / rect.height),
  };
}

const isClickablePollen = p => p.state === 'falling' || p.state === 'grounded' || p.state === 'emitting';

// What a click at (x, y) would hit, in priority order. Returns { kind, entity }
// or null for empty ground. Pure lookup — no side effects — so clicks, the hover
// cursor and tests all share one order.
//   1. AFIDs — first, so one sitting on a flower head can still be squished
//   2. Mature flower petals — above pollen (playtest 4)
//   3. Pollen (falling, grounded, emitting)
//   4. Growing flowers (encourage growth)
//   5. Grass tufts
//   6. Sky — plant a seed
export function pickClickTarget(x, y) {
  for (const afid of state.entities.afids) {
    if (!afid.squished && afid.hitTest(x, y)) return { kind: 'afid', entity: afid };
  }
  for (const flower of state.entities.flowers) {
    if (flower.state === 'mature' && flower.petals > 0 && flower.hitTestHead(x, y)) {
      return { kind: 'petals', entity: flower };
    }
  }
  for (const p of state.entities.pollen) {
    if (isClickablePollen(p) && pointInCircle(x, y, p.x, p.y, CONFIG.POLLEN_RADIUS + 8)) {
      return { kind: 'pollen', entity: p };
    }
  }
  for (const flower of state.entities.flowers) {
    if (flower.state === 'growing' && (flower.hitTestHead(x, y) || flower.hitTestStem(x, y))) {
      return { kind: 'growing', entity: flower };
    }
  }
  for (const grass of state.entities.grass) {
    if (grass.hitTest(x, y)) return { kind: 'grass', entity: grass };
  }
  if (y < CONFIG.GROUND_Y) return { kind: 'sky', entity: null };
  return null;
}

export function handleClick(x, y) {
  const hit = pickClickTarget(x, y);
  if (!hit) return null;
  switch (hit.kind) {
    case 'afid':
      hit.entity.takeDamage(1 + getUpgradeLevel('click_power'));
      break;
    case 'petals':
      hit.entity.dropPetal('clicked');
      break;
    case 'pollen':
      hit.entity.collect({ type: 'box', x: CONFIG.BOX_X + CONFIG.BOX_W / 2, y: CONFIG.BOX_Y });
      break;
    case 'growing':
      hit.entity.encourageGrowth();
      hit.entity.shakeAmount = 2;
      break;
    case 'grass':
      hit.entity.click();
      break;
    case 'sky': {
      const maxPlots = CONFIG.STARTING_PLOTS + getUpgradeLevel('garden_plots');
      const currentCount = state.entities.seeds.length + state.entities.flowers.filter(f => f.state !== 'dying' && f.state !== 'dead').length;
      if (currentCount >= maxPlots) break;
      if (!spendPollen(CONFIG.SEED_COST, 'plant-seed')) break;
      state.entities.seeds.push(new Seed(x, y));
      break;
    }
  }
  return hit;
}

export function initInput(canvasElement) {
  canvas = canvasElement;

  canvas.addEventListener('click', (e) => {
    const { x, y } = getCanvasCoords(e);
    handleClick(x, y);
  });

  // Cursor changes on hover over clickables (the sky isn't one)
  canvas.addEventListener('mousemove', (e) => {
    const { x, y } = getCanvasCoords(e);
    const hit = pickClickTarget(x, y);
    canvas.style.cursor = hit && hit.kind !== 'sky' ? 'pointer' : 'crosshair';
  });
}
