import { CONFIG } from '../config.js';
import { rand, lerp, clamp } from '../utils.js';
import { state } from '../state.js';
import { Pollen } from './Pollen.js';
import { getUpgradeLevel } from '../economy.js';

// ═══════════════════════════════════════════════════════════════
// ENTITY: GRASS
// Ambient rescue. Spawns one at a time with a min-radius exclusion.
// Click a growing tuft to hurry it along (same boost as flowers, Green Thumb
// included); click a mature tuft to drop a single pollen and remove it.
// ═══════════════════════════════════════════════════════════════
export class Grass {
  constructor(x, y) {
    this.type = 'grass';
    this.x = x;
    this.y = y; // base on ground
    this.state = 'growing';
    this.growTime = rand(...CONFIG.GRASS_GROW_TIME);
    this.growElapsed = 0;
    this.height = rand(...CONFIG.GRASS_HEIGHT);
    this.dead = false;
    this.shakeAmount = 0;

    const bladeCount = 3 + Math.floor(Math.random() * 3);
    this.blades = [];
    for (let i = 0; i < bladeCount; i++) {
      this.blades.push({
        angle: rand(-0.45, 0.45),
        lengthMul: rand(0.7, 1.0),
        offsetX: rand(-4, 4),
      });
    }

    const hue = rand(85, 120);
    const sat = rand(45, 70);
    const lit = rand(28, 42);
    this.color = `hsl(${hue}, ${sat}%, ${lit}%)`;
  }

  get growthProgress() {
    return this.state === 'growing' ? clamp(this.growElapsed / this.growTime, 0, 1) : 1;
  }

  get depthScale() {
    const gf = (this.y - CONFIG.GROUND_Y) / CONFIG.GROUND_H;
    return lerp(0.8, 1.0, gf);
  }

  update(dt) {
    if (this.shakeAmount > 0) this.shakeAmount = Math.max(0, this.shakeAmount - dt * 15);
    if (this.state === 'growing') {
      this.growElapsed += dt * 1000;
      if (this.growElapsed >= this.growTime) this.state = 'mature';
    }
  }

  hitTest(px, py) {
    if (this.dead) return false;
    const scale = this.depthScale;
    const w = CONFIG.GRASS_HITBOX_W * scale;
    // Growing tufts are clickable too; a floor keeps tiny sprouts hittable
    const h = Math.max(this.height * this.growthProgress, CONFIG.GRASS_MIN_HITBOX_H) * scale;
    return px >= this.x - w / 2 && px <= this.x + w / 2 &&
           py >= this.y - h - 4 && py <= this.y + 4;
  }

  // Same rule as Flower.encourageGrowth: each click takes a share of the time left
  encourageGrowth() {
    if (this.state !== 'growing') return false;
    const boost = CONFIG.CLICK_GROWTH_BOOST + getUpgradeLevel('growth_boost') * 0.08;
    this.growElapsed += (this.growTime - this.growElapsed) * boost;
    this.shakeAmount = 2;
    if (this.growElapsed >= this.growTime) this.state = 'mature';
    return true;
  }

  click() {
    if (this.dead) return false;
    if (this.state === 'growing') return this.encourageGrowth();
    const scale = this.depthScale;
    const tipY = this.y - this.height * scale;
    state.entities.pollen.push(new Pollen(this.x, tipY, 'grass', { emit: true }));
    this.dead = true;
    return true;
  }

  render(ctx) {
    const scale = this.depthScale;
    const gp = this.growthProgress;
    if (gp <= 0) return;
    const h = this.height * gp * scale;

    let shakeX = 0;
    if (this.shakeAmount > 0) shakeX = Math.sin(this.shakeAmount * 30) * this.shakeAmount;

    ctx.save();
    ctx.strokeStyle = this.color;
    ctx.lineWidth = 1.5 * scale;
    ctx.lineCap = 'round';

    for (const blade of this.blades) {
      const bx = this.x + blade.offsetX * scale + shakeX;
      const bladeH = h * blade.lengthMul;
      const tipX = bx + Math.sin(blade.angle) * bladeH;
      const tipY = this.y - Math.cos(blade.angle) * bladeH;
      ctx.beginPath();
      ctx.moveTo(bx, this.y);
      ctx.quadraticCurveTo(
        bx + Math.sin(blade.angle) * bladeH * 0.3,
        this.y - bladeH * 0.55,
        tipX,
        tipY
      );
      ctx.stroke();
    }
    ctx.restore();
  }
}
