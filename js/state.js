import { CONFIG } from './config.js';

// ═══════════════════════════════════════════════════════════════
// GAME STATE
// ═══════════════════════════════════════════════════════════════
export const state = {
  entities: { seeds: [], flowers: [], pollen: [], afids: [], snails: [], debris: [], beetles: [], grass: [] },
  pollenBank: CONFIG.STARTING_POLLEN,
  afidKills: 0,
  totalPollenEarned: 0,
  shopRevealed: false,
  shopAnimProgress: 0,
  upgrades: {},
  afidSpawnTimer: 0,
  afidSpawnInterval: 0, // current interval in ms (for display)
  afidCycleSegment: 0,  // which subdivision we're in (0 to flowerCount-1)
  afidCycleFlowers: 0,  // flower count driving current cycle
  grassSpawnTimer: 0,
  prestige: 0,
  time: 0,
  lastSnapshot: 0,
  lastSave: 0,
  pollenBoxWiggle: 0,
  idleTime: 0,
  ambientClouds: [],
};

// ═══════════════════════════════════════════════════════════════
// DIRT TEXTURE (generated once, stable across frames)
// ═══════════════════════════════════════════════════════════════
export const dirtRocks = (() => {
  const rocks = [];
  const count = 100;
  const gY = CONFIG.CANVAS_H * CONFIG.SKY_RATIO;
  const gH = CONFIG.CANVAS_H * (1 - CONFIG.SKY_RATIO);
  for (let i = 0; i < count; i++) {
    const x = Math.random() * CONFIG.CANVAS_W;
    const y = gY + 4 + Math.random() * (gH - 8);
    const r = 1.5 + Math.random() * 3;
    const dark = Math.random() < 0.5;
    const alpha = 0.08 + Math.random() * 0.12;
    const color = dark
      ? `rgba(20,15,10,${alpha})`
      : `rgba(60,50,40,${alpha})`;
    // Generate irregular polygon vertices (5-8 points)
    const numVerts = 5 + Math.floor(Math.random() * 4);
    const verts = [];
    for (let v = 0; v < numVerts; v++) {
      const angle = (v / numVerts) * Math.PI * 2;
      const jitter = 0.5 + Math.random() * 0.7; // 50-120% of base radius
      verts.push({ dx: Math.cos(angle) * r * jitter, dy: Math.sin(angle) * r * jitter });
    }
    rocks.push({ x, y, color, verts });
  }
  return rocks;
})();
