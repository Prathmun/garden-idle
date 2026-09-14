import { state } from './state.js';

// ═══════════════════════════════════════════════════════════════
// LOGGING
// ═══════════════════════════════════════════════════════════════
export function logSnapshot() {
  const snap = {
    time: Math.round(state.time),
    flowers: state.entities.flowers.length,
    totalPetals: state.entities.flowers.reduce((s, f) => s + f.petals, 0),
    groundPollen: state.entities.pollen.filter(p => p.state === 'grounded').length,
    bank: state.pollenBank,
    afids: state.entities.afids.length,
    snails: state.entities.snails.length,
    upgrades: { ...state.upgrades },
  };
  console.log('[SNAPSHOT]', JSON.stringify(snap));
}

export function logEconomy(type, amount, source) {
  console.log('[ECONOMY]', JSON.stringify({ type, amount, source, bank: state.pollenBank, time: Math.round(state.time) }));
}
