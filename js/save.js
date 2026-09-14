import { CONFIG } from './config.js';
import { state } from './state.js';
import { Pollen } from './entities/Pollen.js';

// ═══════════════════════════════════════════════════════════════
// SAVE / LOAD
// ═══════════════════════════════════════════════════════════════
export function saveGame() {
  const groundedPollen = state.entities.pollen
    .filter(p => !p.dead && (p.state === 'grounded' || p.state === 'falling'))
    .map(p => ({ x: p.x, y: p.targetY || p.y }));

  const data = {
    pollenBank: state.pollenBank,
    totalPollenEarned: state.totalPollenEarned,
    shopRevealed: state.shopRevealed,
    upgrades: { ...state.upgrades },
    afidKills: state.afidKills || 0,
    prestige: state.prestige || 0,
    pollen: groundedPollen,
    version: 6,
  };
  try {
    localStorage.setItem(CONFIG.SAVE_KEY, JSON.stringify(data));
  } catch (e) { /* silent fail */ }
}

export function loadGame() {
  try {
    const raw = localStorage.getItem(CONFIG.SAVE_KEY);
    if (!raw) return false;
    const data = JSON.parse(raw);
    if (data.version < 2 || data.version > 6) return false;
    state.pollenBank = data.pollenBank || 0;
    state.totalPollenEarned = data.totalPollenEarned || 0;
    state.shopRevealed = data.shopRevealed || false;
    state.upgrades = data.upgrades || {};
    state.afidKills = data.afidKills || 0;
    state.prestige = data.prestige || 0;

    // Migrate v3/v4 saves: old beetleArrived flag → beetle upgrade
    if (data.beetleArrived && !state.upgrades.beetle) {
      state.upgrades.beetle = 1;
    }

    // v4+: restore grounded pollen
    if (data.pollen && Array.isArray(data.pollen)) {
      for (const p of data.pollen) {
        const pollen = new Pollen(p.x, p.y, 'restored');
        pollen.state = 'grounded';
        pollen.targetY = p.y;
        state.entities.pollen.push(pollen);
      }
    }
    return true;
  } catch (e) { return false; }
}
