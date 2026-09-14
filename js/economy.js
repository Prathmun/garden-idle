import { CONFIG } from './config.js';
import { state } from './state.js';
import { logEconomy } from './logging.js';
import { Snail } from './entities/Snail.js';
import { DungBeetle } from './entities/DungBeetle.js';

// ═══════════════════════════════════════════════════════════════
// UPGRADE HELPERS
// ═══════════════════════════════════════════════════════════════
export function getUpgradeLevel(id) { return state.upgrades[id] || 0; }

export function getEffective(base, upgradeId, perLevel) {
  return base + getUpgradeLevel(upgradeId) * perLevel;
}

// Snail charge payout per band crossed
export function getSnailStepValue() {
  return getEffective(CONFIG.SNAIL_STEP_VALUE, 'snail_charge_value', CONFIG.SNAIL_STEP_VALUE_PER_LEVEL);
}

// ═══════════════════════════════════════════════════════════════
// ECONOMY HELPERS
// ═══════════════════════════════════════════════════════════════

// openShop is set by shop.js to avoid circular dependency
let _openShop = null;
export function setOpenShopCallback(fn) { _openShop = fn; }

export function addPollen(amount, source) {
  state.pollenBank += amount;
  state.totalPollenEarned += amount;
  logEconomy('earned', amount, source);
  checkShopReveal();
}

export function spendPollen(amount, dest) {
  if (state.pollenBank < amount) return false;
  state.pollenBank -= amount;
  logEconomy('spent', amount, dest);
  return true;
}

function checkShopReveal() {
  if (!state.shopRevealed && state.totalPollenEarned >= CONFIG.SHOP_THRESHOLD) {
    state.shopRevealed = true;
    state.shopAnimProgress = 0;
    if (_openShop) _openShop();
  }
}

// ═══════════════════════════════════════════════════════════════
// UPGRADE DEFINITIONS
// ═══════════════════════════════════════════════════════════════
export const UPGRADES = [
  {
    id: 'garden_plots', name: 'Garden Plots',
    desc: '+1 max plants/seeds at once',
    baseCost: CONFIG.PLOT_UPGRADE_COST,
    linearCost: true, // uses linear scaling instead of exponential
    effect: lvl => `${CONFIG.STARTING_PLOTS + lvl} plots`,
  },
  {
    id: 'petal_count', name: 'Petal Count',
    desc: '+1 starting petal per flower (AFIDs grow stronger)',
    baseCost: 15, effect: lvl => `${1 + Math.min(lvl, 3) + CONFIG.STARTING_PETALS[0]}–${3 + Math.min(lvl, 3) + CONFIG.STARTING_PETALS[0]} petals`,
  },
  {
    id: 'click_power', name: 'Click Power',
    desc: '+1 damage per click on AFIDs',
    baseCost: 25, effect: lvl => `${1 + lvl} dmg`,
  },
  {
    id: 'growth_boost', name: 'Green Thumb',
    desc: 'Bigger growth boost on click',
    baseCost: 10, effect: lvl => `${Math.round((CONFIG.CLICK_GROWTH_BOOST + lvl * 0.08) * 100)}% boost`,
  },
  {
    id: 'growth_speed', name: 'Growth Speed',
    desc: 'Flowers grow faster',
    baseCost: 20, effect: lvl => `${Math.round((1 + lvl * 0.2) * 100)}% speed`,
  },
  {
    id: 'spacing', name: 'Elbow Room',
    desc: 'Crowded plants suffer less',
    baseCost: 30, maxLevel: 5, requires: 'garden_plots',
    effect: lvl => `−${Math.round(lvl * CONFIG.SPACING_UPGRADE_PER_LEVEL * 100)}% crowding`,
  },
  {
    id: 'snail', name: 'Hire Snail',
    desc: 'Auto-collects pollen from the ground',
    baseCost: 20, maxLevel: 1,
    effect: lvl => lvl > 0 ? 'Hired!' : 'Collect pollen automatically',
    onBuy: () => { state.entities.snails.push(new Snail(CONFIG.CANVAS_W / 2)); },
  },
  {
    id: 'snail_speed', name: 'Snail Speed',
    desc: 'Snail moves faster',
    baseCost: 30, requires: 'snail',
    effect: lvl => `${Math.round((1 + lvl * 0.3) * 100)}% speed`,
  },
  {
    id: 'snail_capacity', name: 'Snail Pouch',
    desc: '+1 pollen per snail trip',
    baseCost: 40, requires: 'snail',
    effect: lvl => `carries ${CONFIG.SNAIL_CAPACITY + lvl}`,
  },
  {
    // Range: finite, one band per level. Starts well above pack cost and scales faster —
    // pack limits charge early, range limits it late.
    id: 'snail_range', name: 'Homesick Heart',
    desc: 'Pollen is worth more the farther he strays',
    flavor: "He's never liked leaving home. Every inch past the flowerbeds weighs a little heavier on his shell, and he frets the whole way out. But oh, the way back. The farther he strays from the box, the more he misses it, and the prouder he is of every grain he carries home. The Ladybug Court calls it devotion. He calls it being very, very brave.",
    baseCost: 150, costScale: 2.6, maxLevel: CONFIG.SNAIL_BANDS, requires: 'snail',
    effect: lvl => `${lvl * 20}% of the garden · up to ×${(1 + lvl * getSnailStepValue()).toFixed(1)}`,
  },
  {
    // Charge value: indefinite, exponential cost
    id: 'snail_charge_value', name: 'Homecoming Pride',
    desc: 'Each band he crosses is worth more',
    baseCost: 60, requires: 'snail_range',
    effect: lvl => `×${(CONFIG.SNAIL_STEP_VALUE + lvl * CONFIG.SNAIL_STEP_VALUE_PER_LEVEL).toFixed(1)} per band`,
  },
  {
    id: 'beetle', name: 'Hire Beetle',
    desc: 'A dung beetle that hunts AFIDs',
    baseCost: 35, maxLevel: 1,
    effect: lvl => lvl > 0 ? 'Hired!' : 'Auto-damages AFIDs',
    onBuy: () => {
      const fromRight = Math.random() > 0.5;
      const startX = fromRight ? CONFIG.CANVAS_W + 30 : -30;
      state.entities.beetles.push(new DungBeetle(startX));
    },
  },
  {
    id: 'beetle_damage', name: 'Beetle Damage',
    desc: '+1 beetle damage per hit',
    baseCost: 20, logCost: true, requires: 'beetle',
    effect: lvl => `${CONFIG.BEETLE_BALL_DAMAGE + lvl} dmg`,
  },
  {
    id: 'beetle_speed', name: 'Beetle Speed',
    desc: 'Beetle moves faster',
    baseCost: 20, logCost: true, requires: 'beetle',
    effect: lvl => `+${lvl * 8} speed`,
  },
];

export function getUpgradeCost(upg) {
  const lvl = getUpgradeLevel(upg.id);
  if (upg.linearCost) return upg.baseCost * (lvl + 1);
  if (upg.logCost) return Math.ceil(upg.baseCost * Math.log2(lvl + 2));
  if (upg.costScale) return Math.ceil(upg.baseCost * Math.pow(upg.costScale, lvl));
  return Math.ceil(upg.baseCost * Math.pow(CONFIG.UPGRADE_COST_SCALE, lvl));
}

// ═══════════════════════════════════════════════════════════════
// PRESTIGE
// Cost: PRESTIGE_COST_BASE * (n+1)^2 where n = current prestige count.
// Effect: wipe garden + upgrades + pollen; increment prestige counter.
// First prestige unlocks seed-drop-on-flower-death and shifts flower
// centers blue. totalPollenEarned and afidKills persist as lifetime stats.
// ═══════════════════════════════════════════════════════════════
export function getPrestigeCost() {
  const n = state.prestige;
  return CONFIG.PRESTIGE_COST_BASE * (n + 1) * (n + 1);
}

export function isPrestigeVisible() {
  const plotCount = (state.upgrades.garden_plots || 0) + CONFIG.STARTING_PLOTS;
  return plotCount >= CONFIG.PRESTIGE_PLOT_GATE;
}

export function getSeedDropChance() {
  // Pre-first-prestige: flowers do not drop seeds.
  // Post: base 5% + 2% per additional prestige level.
  if (state.prestige <= 0) return 0;
  return CONFIG.SEED_DROP_CHANCE + (state.prestige - 1) * 0.02;
}

export function doPrestige() {
  state.prestige += 1;
  state.pollenBank = CONFIG.STARTING_POLLEN;
  state.upgrades = {};
  state.shopRevealed = false;
  state.shopAnimProgress = 0;
  state.afidSpawnTimer = 0;
  state.afidSpawnInterval = 0;
  state.afidCycleSegment = 0;
  state.afidCycleFlowers = 0;
  // Prime the grass spawner so the next tick gives the player something to click
  // instead of the full 18s wait.
  state.grassSpawnTimer = CONFIG.GRASS_SPAWN_INTERVAL;
  state.entities.seeds = [];
  state.entities.flowers = [];
  state.entities.pollen = [];
  state.entities.afids = [];
  state.entities.snails = [];
  state.entities.beetles = [];
  state.entities.debris = [];
  state.entities.grass = [];
  logEconomy('prestige', state.prestige, 'ascend');
}
