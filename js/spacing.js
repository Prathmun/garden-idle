import { CONFIG } from './config.js';
import { state } from './state.js';
import { clamp } from './utils.js';
import { getUpgradeLevel } from './economy.js';

// ═══════════════════════════════════════════════════════════════
// PLANT SPACING — nudge on landing + live crowding health
// ═══════════════════════════════════════════════════════════════

// Depth (the random y) counts less than left-right, so the player isn't
// punished much for a decision they didn't make.
export function plantDist(ax, ay, bx, by) {
  return Math.hypot(ax - bx, (ay - by) * CONFIG.CROWD_DEPTH_WEIGHT);
}

const FIELD_L = 10;
const FIELD_R = CONFIG.CANVAS_W - 10;

// Slide a landing seed to the nearest clear x, searching outward on both sides.
// Plants can still sit pretty close, just not pixel close. Soft rule: if nothing
// is clear within NUDGE_SEARCH, the seed lands where it fell.
export function resolveNudge(x, y) {
  const R = CONFIG.NUDGE_RADIUS;
  if (R <= 0) return x;
  const others = [];
  for (const f of state.entities.flowers) if (f.state !== 'dying') others.push([f.x, f.y]);
  for (const s of state.entities.seeds) if (s.state === 'skid') others.push([s.toX, s.y]);
  const clear = cx => others.every(o => plantDist(cx, y, o[0], o[1]) >= R);
  if (clear(x)) return x;
  // Prefer sliding away from the nearest neighbour, like bouncing off its leaves
  let near = others[0], nd = Infinity;
  for (const o of others) {
    const d = plantDist(x, y, o[0], o[1]);
    if (d < nd) { nd = d; near = o; }
  }
  const side = Math.abs(x - near[0]) < 0.01 ? (Math.random() < 0.5 ? -1 : 1) : Math.sign(x - near[0]);
  for (let off = 1; off <= CONFIG.NUDGE_SEARCH; off++) {
    for (const s of [side, -side]) {
      const cx = x + s * off;
      if (cx >= FIELD_L && cx <= FIELD_R && clear(cx)) return cx;
    }
  }
  return x;
}

export function crowdStrength() {
  return CONFIG.CROWD_STRENGTH * Math.max(0, 1 - getUpgradeLevel('spacing') * CONFIG.SPACING_UPGRADE_PER_LEVEL);
}

// Live, every frame: each plant's target health from its neighbours
// (closer ones count more). A plant perks up when a neighbour dies.
export function updateCrowding() {
  const R = CONFIG.CROWD_RADIUS;
  const s = crowdStrength();
  const alive = state.entities.flowers.filter(f => f.state !== 'dying');
  for (const f of alive) {
    let c = 0;
    for (const g of alive) {
      if (g === f) continue;
      const d = plantDist(f.x, f.y, g.x, g.y);
      if (d < R) c += 1 - d / R;
    }
    f.crowd = c;
    f.targetHealth = clamp(1 - s * c, CONFIG.HEALTH_FLOOR, 1);
    // New plants start at their crowded health rather than fading down to it
    if (!f.healthPrimed) { f.health = f.targetHealth; f.healthPrimed = true; }
  }
}
