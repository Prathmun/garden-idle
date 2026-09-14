import { CONFIG } from './config.js';
import { state } from './state.js';
import { dist, pointInCircle } from './utils.js';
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

export function initInput(canvasElement) {
  canvas = canvasElement;

  canvas.addEventListener('click', (e) => {
    const { x, y } = getCanvasCoords(e);

    // Priority 1: Clickable pollen (falling + grounded)
    const clickablePollen = state.entities.pollen.filter(p => p.state === 'falling' || p.state === 'grounded' || p.state === 'emitting');
    for (const p of clickablePollen) {
      if (pointInCircle(x, y, p.x, p.y, CONFIG.POLLEN_RADIUS + 8)) {
        p.collect({ type: 'box', x: CONFIG.BOX_X + CONFIG.BOX_W / 2, y: CONFIG.BOX_Y });
        return;
      }
    }

    // Priority 2: AFIDs
    for (const afid of state.entities.afids) {
      if (!afid.squished && afid.hitTest(x, y)) {
        const dmg = 1 + getUpgradeLevel('click_power');
        afid.takeDamage(dmg);
        return;
      }
    }

    // Priority 3: Mature flower petals
    const matureFlowers = state.entities.flowers.filter(f => f.state === 'mature' && f.petals > 0);
    for (const flower of matureFlowers) {
      if (flower.hitTestHead(x, y)) {
        flower.dropPetal('clicked');
        return;
      }
    }

    // Priority 4: Growing flowers (encourage growth)
    const growingFlowers = state.entities.flowers.filter(f => f.state === 'growing');
    for (const flower of growingFlowers) {
      if (flower.hitTestHead(x, y) || flower.hitTestStem(x, y)) {
        flower.encourageGrowth();
        flower.shakeAmount = 2;
        return;
      }
    }

    // Priority 5: Grass tuft — drop one pollen
    for (const grass of state.entities.grass) {
      if (grass.hitTest(x, y)) {
        grass.click();
        return;
      }
    }

    // Priority 6: Sky — plant seed
    if (y < CONFIG.GROUND_Y) {
      const maxPlots = CONFIG.STARTING_PLOTS + getUpgradeLevel('garden_plots');
      const currentCount = state.entities.seeds.length + state.entities.flowers.filter(f => f.state !== 'dying' && f.state !== 'dead').length;
      if (currentCount >= maxPlots) return;
      if (!spendPollen(CONFIG.SEED_COST, 'plant-seed')) return;
      state.entities.seeds.push(new Seed(x, y));
    }
  });

  // Cursor changes on hover over clickables
  canvas.addEventListener('mousemove', (e) => {
    const { x, y } = getCanvasCoords(e);

    // Check pollen
    for (const p of state.entities.pollen) {
      if ((p.state === 'falling' || p.state === 'grounded' || p.state === 'emitting') &&
          pointInCircle(x, y, p.x, p.y, CONFIG.POLLEN_RADIUS + 8)) {
        canvas.style.cursor = 'pointer';
        return;
      }
    }

    // Check AFIDs
    for (const afid of state.entities.afids) {
      if (!afid.squished && afid.hitTest(x, y)) {
        canvas.style.cursor = 'pointer';
        return;
      }
    }

    // Check mature flower heads
    for (const f of state.entities.flowers) {
      if (f.state === 'mature' && f.petals > 0 && f.hitTestHead(x, y)) {
        canvas.style.cursor = 'pointer';
        return;
      }
    }

    // Check growing flowers
    for (const f of state.entities.flowers) {
      if (f.state === 'growing' && (f.hitTestHead(x, y) || f.hitTestStem(x, y))) {
        canvas.style.cursor = 'pointer';
        return;
      }
    }

    // Check grass
    for (const g of state.entities.grass) {
      if (g.hitTest(x, y)) {
        canvas.style.cursor = 'pointer';
        return;
      }
    }

    canvas.style.cursor = 'crosshair';
  });
}
