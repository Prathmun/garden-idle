// ═══════════════════════════════════════════════════════════════
// CONFIGURATION — All tunable dials in one place
// ═══════════════════════════════════════════════════════════════
export const CONFIG = {
  CANVAS_W: 960,
  CANVAS_H: 640,
  SKY_RATIO: 0.8,
  get GROUND_Y() { return this.CANVAS_H * this.SKY_RATIO; },
  get GROUND_H() { return this.CANVAS_H * (1 - this.SKY_RATIO); },

  // Colors
  SKY_TOP: '#87CEEB',
  SKY_BOTTOM: '#b8e4f9',
  GROUND_TOP: '#8B7355',
  GROUND_BOTTOM: '#6B4226',

  // Flower lifecycle
  GROWTH_TIME: [24000, 36000],
  MATURITY_ANIM_DURATION: [1500, 2500],
  STARTING_PETALS: [3, 5],
  PETAL_DROP_INTERVAL: [5000, 9000],
  SEED_DROP_CHANCE: 0.05,
  SEED_DROP_CHECK_INTERVAL: 8000,
  CLICK_GROWTH_BOOST: 0.15,
  FLOWER_STEM_HEIGHT: [60, 100],
  FLOWER_HEAD_RADIUS: [10, 14],
  FLOWER_PETAL_LENGTH: [14, 22],
  FLOWER_DEPTH_RANGE: [0.15, 0.85], // fraction of ground height

  // Seed
  SEED_FALL_SPEED: 200,
  SEED_RADIUS: 4,
  SEED_COST: 2,             // pollen cost to plant a seed
  STARTING_POLLEN: 0,       // player earns first pollen from grass

  // Prestige — triggered via shop upgrade when plot count >= gate.
  // First prestige unlocks seed-drop-on-flower-death and shifts flower centers blue.
  PRESTIGE_PLOT_GATE: 5,
  PRESTIGE_COST_BASE: 10000,  // cost formula: PRESTIGE_COST_BASE * (n+1)^2, n = current prestige
  FLOWER_CENTER_BASE_RGB: [218, 165, 32],      // gold
  FLOWER_CENTER_BASE_DYING_RGB: [165, 90, 32],
  FLOWER_CENTER_PRESTIGE_RGB: [74, 144, 217],  // blue after first prestige
  FLOWER_CENTER_PRESTIGE_DYING_RGB: [55, 90, 140],
  STARTING_PLOTS: 1,        // initial max concurrent plants+seeds
  PLOT_UPGRADE_COST: 5,     // linear cost per plot upgrade

  // Grass — ambient rescue trickle. One blade holds one pollen.
  // Spawns one at a time with a min-radius exclusion against existing grass,
  // so density is capped geometrically rather than numerically.
  GRASS_SPAWN_INTERVAL: 18000,   // ms between spawn attempts
  GRASS_SPAWN_RETRIES: 12,       // rejection-sampling attempts per tick
  GRASS_MIN_RADIUS: 110,         // min distance between grass tufts
  GRASS_GROW_TIME: [14000, 20000],
  GRASS_HEIGHT: [16, 26],
  GRASS_HITBOX_W: 18,
  GRASS_X_MARGIN_LEFT: 110,      // clear of the pollen box
  GRASS_X_MARGIN_RIGHT: 20,

  // Pollen
  POLLEN_RADIUS: 4,
  POLLEN_FALL_SPEED: [20, 40],
  POLLEN_DRIFT: [-25, 25],
  POLLEN_GLOW: true,
  POLLEN_GROUND_LIFETIME: 60000,

  // AFIDs (Artificial Flower Inevitable Destroyers)
  AFID_CYCLE_BASE: 60000,
  AFID_SPEED: [31, 56],
  AFID_BITES: 10,
  AFID_TARGET_COUNT: 3,
  AFID_BITE_TIME: 1200,
  AFID_HP_PER_FLOWERS: 5,
  AFID_POLLEN_DETECT_RANGE: 80,
  AFID_BODY_W: 14,
  AFID_BODY_H: 8,

  // Snail
  SNAIL_SPEED: 30,
  SNAIL_CAPACITY: 1,
  SNAIL_DETECT_RANGE: 1000,

  // Dung Beetle
  BEETLE_SPEED: 30,
  BEETLE_DETECT_RANGE: 1200,
  BEETLE_BALL_RADIUS: 7,
  BEETLE_BALL_DAMAGE: 1,
  BEETLE_HIT_COOLDOWN: 1.0,      // seconds between attacks

  // Pollen box
  BOX_X: 30,
  BOX_W: 55,
  BOX_H: 45,
  get BOX_Y() { return this.GROUND_Y + 15; },

  // Economy
  SHOP_THRESHOLD: 10,
  UPGRADE_COST_SCALE: 1.8,

  // Logging
  SNAPSHOT_INTERVAL: 5000,
  DEBUG_MODE: false,

  // Save
  SAVE_INTERVAL: 10000,
  SAVE_KEY: 'garden-idle-save',
};
