import { CONFIG } from './config.js';
import { state } from './state.js';
import { getUpgradeLevel } from './economy.js';
import { rand, dist } from './utils.js';
import { Afid } from './entities/Afid.js';
import { Cloud } from './entities/Cloud.js';
import { Grass } from './entities/Grass.js';

// ═══════════════════════════════════════════════════════════════
// AFID SPAWNER
// ═══════════════════════════════════════════════════════════════
function getAfidSpawnInterval() {
  const plotLevel = CONFIG.STARTING_PLOTS + getUpgradeLevel('garden_plots');
  if (plotLevel < 5) return 0;
  if (plotLevel < 10) return 60000;
  if (plotLevel < 15) return 30000;
  if (plotLevel < 30) return 20000;
  return 12000;
}

export function updateAfidSpawner(dt) {
  const interval = getAfidSpawnInterval();

  if (interval === 0 || !state.shopRevealed) {
    state.afidSpawnTimer = 0;
    state.afidSpawnInterval = 0;
    return;
  }

  const flowerCount = state.entities.flowers.filter(
    f => f.state !== 'dying' && f.state !== 'dead'
  ).length;
  const groundPollenCount = state.entities.pollen.filter(p => p.state === 'grounded').length;
  if (flowerCount === 0 && groundPollenCount === 0) {
    state.afidSpawnTimer = 0;
    state.afidSpawnInterval = 0;
    return;
  }

  state.afidSpawnInterval = interval;
  state.afidSpawnTimer += dt * 1000;
  if (state.afidSpawnTimer >= interval) {
    state.afidSpawnTimer -= interval;
    state.entities.afids.push(new Afid());
  }
}

// ═══════════════════════════════════════════════════════════════
// GRASS SPAWNER — rejection-sampling, min-radius exclusion
// ═══════════════════════════════════════════════════════════════
export function trySpawnGrass() {
  const minR = CONFIG.GRASS_MIN_RADIUS;
  const xMin = CONFIG.GRASS_X_MARGIN_LEFT;
  const xMax = CONFIG.CANVAS_W - CONFIG.GRASS_X_MARGIN_RIGHT;
  const yMin = CONFIG.GROUND_Y + CONFIG.GROUND_H * 0.15;
  const yMax = CONFIG.GROUND_Y + CONFIG.GROUND_H * 0.85;
  for (let i = 0; i < CONFIG.GRASS_SPAWN_RETRIES; i++) {
    const x = rand(xMin, xMax);
    const y = rand(yMin, yMax);
    let ok = true;
    for (const g of state.entities.grass) {
      if (dist(x, y, g.x, g.y) < minR) { ok = false; break; }
    }
    if (ok) {
      state.entities.grass.push(new Grass(x, y));
      return true;
    }
  }
  return false;
}

export function updateGrassSpawner(dt) {
  state.grassSpawnTimer += dt * 1000;
  if (state.grassSpawnTimer >= CONFIG.GRASS_SPAWN_INTERVAL) {
    state.grassSpawnTimer -= CONFIG.GRASS_SPAWN_INTERVAL;
    trySpawnGrass();
  }
}

// ═══════════════════════════════════════════════════════════════
// AMBIENT / IDLE
// ═══════════════════════════════════════════════════════════════
export function updateAmbient(dt) {
  const isIdle = state.entities.flowers.length === 0 &&
                 state.entities.seeds.length === 0 &&
                 state.entities.afids.length === 0;

  if (isIdle || Math.random() < 0.001) {
    if (state.ambientClouds.length < 3 && Math.random() < dt * (isIdle ? 0.3 : 0.05)) {
      state.ambientClouds.push(new Cloud());
    }
  }

  state.ambientClouds = state.ambientClouds.filter(c => c.update(dt));
}
