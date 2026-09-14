import { CONFIG } from '../config.js';
import { rand, randInt, clamp } from '../utils.js';
import { state } from '../state.js';
import { Flower } from './Flower.js';
import { getUpgradeLevel } from '../economy.js';
import { resolveNudge } from '../spacing.js';

const SKID_TIME = 0.3; // seconds to slide to a nudged spot

// ═══════════════════════════════════════════════════════════════
// ENTITY: SEED
// ═══════════════════════════════════════════════════════════════
export class Seed {
  constructor(x, startY) {
    this.type = 'seed';
    this.x = x;
    this.y = startY;
    this.targetY = CONFIG.GROUND_Y + rand(
      CONFIG.GROUND_H * CONFIG.FLOWER_DEPTH_RANGE[0],
      CONFIG.GROUND_H * CONFIG.FLOWER_DEPTH_RANGE[1]
    );
    this.speed = CONFIG.SEED_FALL_SPEED;
    this.wobble = 0;
    this.state = 'falling'; // falling → (skid) → sprouts
    this.dead = false;
  }

  update(dt) {
    if (this.state === 'skid') {
      this.skidT += dt / SKID_TIME;
      const k = clamp(this.skidT, 0, 1);
      this.x = this.fromX + (this.toX - this.fromX) * k * (2 - k); // ease-out slide
      if (this.skidT >= 1) this.sprout();
      return;
    }
    this.wobble += dt * 5;
    this.x += Math.sin(this.wobble) * 0.5;
    this.y += this.speed * dt;
    if (this.y >= this.targetY) {
      this.y = this.targetY;
      this.land();
    }
  }

  // Too close to another plant? Skid sideways to the nearest clear spot first.
  land() {
    const nx = resolveNudge(this.x, this.y);
    if (Math.abs(nx - this.x) > 0.5) {
      this.state = 'skid';
      this.fromX = this.x;
      this.toX = nx;
      this.skidT = 0;
    } else {
      this.sprout();
    }
  }

  sprout() {
    this.dead = true;
    const petals = randInt(
      CONFIG.STARTING_PETALS[0] + getUpgradeLevel('petal_count'),
      CONFIG.STARTING_PETALS[1] + getUpgradeLevel('petal_count')
    );
    state.entities.flowers.push(new Flower(this.x, this.y, petals));
  }

  render(ctx) {
    ctx.save();
    ctx.translate(this.x, this.y);
    ctx.rotate(Math.sin(this.wobble) * 0.3);
    // Seed shape: small teardrop
    ctx.fillStyle = '#8B6914';
    ctx.beginPath();
    ctx.ellipse(0, 0, CONFIG.SEED_RADIUS * 0.6, CONFIG.SEED_RADIUS, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = '#6B4F10';
    ctx.lineWidth = 0.5;
    ctx.stroke();
    ctx.restore();
  }
}
