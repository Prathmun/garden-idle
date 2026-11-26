import { CONFIG } from './config.js';
import { state } from './state.js';
import { saveGame, loadGame } from './save.js';
import { getUpgradeLevel } from './economy.js';
import { openShop, initShopListeners, renderUpgradeList, drawAmbassador, updateAmbassadorSpeech } from './shop.js';
import { initInput } from './input.js';
import { updateAfidSpawner, updateAmbient, updateGrassSpawner, trySpawnGrass } from './spawner.js';
import { render } from './renderer.js';
import { updateCrowding } from './spacing.js';
import { logSnapshot } from './logging.js';
import { Snail, SNAIL_HOME_X } from './entities/Snail.js';
import { updateEffects } from './effects.js';
import { DungBeetle } from './entities/DungBeetle.js';

// ═══════════════════════════════════════════════════════════════
// CANVAS SCALING
// ═══════════════════════════════════════════════════════════════
const canvas = document.getElementById('game-canvas');
const gameCtx = canvas.getContext('2d');

function resizeCanvas() {
  const maxW = window.innerWidth;
  const maxH = window.innerHeight;
  const scaleX = maxW / CONFIG.CANVAS_W;
  const scaleY = maxH / CONFIG.CANVAS_H;
  const scale = Math.min(scaleX, scaleY, 1.5); // cap at 1.5x

  canvas.style.width = Math.floor(CONFIG.CANVAS_W * scale) + 'px';
  canvas.style.height = Math.floor(CONFIG.CANVAS_H * scale) + 'px';
}

window.addEventListener('resize', resizeCanvas);

// ═══════════════════════════════════════════════════════════════
// GAME LOOP
// ═══════════════════════════════════════════════════════════════
let lastTime = 0;

function gameLoop(timestamp) {
  const rawDt = (timestamp - lastTime) / 1000;
  const dt = Math.min(rawDt, 0.1); // cap to prevent spiral
  lastTime = timestamp;
  state.time += dt;
  state._lastFrame = timestamp;

  // Plant crowding → health targets (before flowers update)
  updateCrowding();

  // Update all entities
  for (const seed of state.entities.seeds) seed.update(dt);
  for (const flower of state.entities.flowers) flower.update(dt);
  for (const pollen of state.entities.pollen) pollen.update(dt);
  for (const afid of state.entities.afids) afid.update(dt);
  for (const snail of state.entities.snails) snail.update(dt);
  for (const debris of state.entities.debris) debris.update(dt);
  for (const beetle of state.entities.beetles) beetle.update(dt);
  for (const grass of state.entities.grass) grass.update(dt);

  // Remove dead entities
  state.entities.seeds = state.entities.seeds.filter(s => !s.dead);
  state.entities.flowers = state.entities.flowers.filter(f => !f.dead);
  state.entities.pollen = state.entities.pollen.filter(p => !p.dead);
  state.entities.afids = state.entities.afids.filter(a => !a.dead);
  state.entities.debris = state.entities.debris.filter(d => !d.dead);
  state.entities.grass = state.entities.grass.filter(g => !g.dead);

  // AFID spawner
  updateAfidSpawner(dt);

  // Grass spawner
  updateGrassSpawner(dt);

  // Ambient
  updateAmbient(dt);

  // Snail turn-in effects
  updateEffects(dt);

  // Pollen box wiggle decay
  if (state.pollenBoxWiggle > 0) {
    state.pollenBoxWiggle = Math.max(0, state.pollenBoxWiggle - dt * 2);
  }


  // Update shop button states
  if (state.shopRevealed && state.time - (state._lastShopUpdate || 0) > 0.5) {
    state._lastShopUpdate = state.time;
    renderUpgradeList();
  }

  // Ambassador animation + speech
  if (state.shopRevealed) {
    drawAmbassador();
    updateAmbassadorSpeech();
  }

  // Auto-save
  state.lastSave += dt * 1000;
  if (state.lastSave >= CONFIG.SAVE_INTERVAL) {
    state.lastSave = 0;
    saveGame();
  }

  // Logging snapshot
  state.lastSnapshot += dt * 1000;
  if (state.lastSnapshot >= CONFIG.SNAPSHOT_INTERVAL) {
    state.lastSnapshot = 0;
    logSnapshot();
  }

  // Render
  render(gameCtx);

  requestAnimationFrame(gameLoop);
}

// ═══════════════════════════════════════════════════════════════
// INITIALIZATION
// ═══════════════════════════════════════════════════════════════
function init() {
  const loaded = loadGame();

  // Spawn snail only if upgrade was purchased in a previous save
  if (getUpgradeLevel('snail')) {
    state.entities.snails.push(new Snail(SNAIL_HOME_X));
  }

  // Spawn beetle if purchased in a previous save
  if (getUpgradeLevel('beetle') && state.entities.beetles.length === 0) {
    const beetle = new DungBeetle(CONFIG.CANVAS_W / 2);
    beetle.state = 'patrolling';
    state.entities.beetles.push(beetle);
  }

  // If shop was revealed in save, open it
  if (state.shopRevealed) {
    openShop();
  }

  // Ensure at least one grass visible on load/start — it grows from the beginning
  // so the first session teaches "click green things" before anything else.
  if (state.entities.grass.length === 0) {
    trySpawnGrass();
  }

  // Initialize input and shop listeners
  initInput(canvas);
  initShopListeners();

  resizeCanvas();

  // Start game loop
  lastTime = performance.now();
  requestAnimationFrame(gameLoop);

  console.log('[INIT]', loaded ? 'Save loaded' : 'Fresh start', { bank: state.pollenBank, upgrades: state.upgrades });
}

// Debug toggle: press 'D'
document.addEventListener('keydown', (e) => {
  if (e.key === 'd' || e.key === 'D') {
    CONFIG.DEBUG_MODE = !CONFIG.DEBUG_MODE;
    if (!CONFIG.DEBUG_MODE) {
      document.getElementById('debug-panel').classList.remove('visible');
    }
  }
  // Reset save: press 'R' (with confirmation)
  if (e.key === 'r' || e.key === 'R') {
    if (e.ctrlKey) {
      if (confirm('Reset all save data?')) {
        localStorage.removeItem(CONFIG.SAVE_KEY);
        location.reload();
      }
    }
  }
});

init();
