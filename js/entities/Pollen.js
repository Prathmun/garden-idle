import { CONFIG } from '../config.js';
import { rand, dist, clamp } from '../utils.js';
import { addPollen } from '../economy.js';
import { state } from '../state.js';

// ═══════════════════════════════════════════════════════════════
// ENTITY: POLLEN
// ═══════════════════════════════════════════════════════════════
export class Pollen {
  constructor(x, y, source, opts = {}) {
    this.type = 'pollen';
    this.x = x;
    this.y = y;
    this.source = source;
    this.fallSpeed = rand(...CONFIG.POLLEN_FALL_SPEED);
    this.driftX = rand(...CONFIG.POLLEN_DRIFT);
    this.driftPhase = rand(0, Math.PI * 2);
    this.targetY = CONFIG.GROUND_Y + rand(5, CONFIG.GROUND_H * 0.6);
    this.dead = false;
    this.groundTime = 0;
    this.glow = rand(0.3, 0.7);
    this.glowDir = 1;

    // For snail carry
    this.carriedBy = null;
    // For collection animation
    this.collectTarget = null;
    this.collectSpeed = 300;

    // For bounce-then-fly (player click only)
    this.bounceVY = 0;
    this.bounceOriginY = 0;
    this.bounceGravity = 600;
    this.bouncePeaked = false;
    this.flashTimer = 0;

    // Emit: small ballistic pop (e.g. released from grass). Roughly 1/3 of the
    // collection-bounce impulse so it feels like a seed shake, not a launch.
    if (opts.emit) {
      this.state = 'emitting';
      this.emitVX = rand(-50, 50);
      this.emitVY = -rand(50, 75);
      this.emitGravity = 600;
    } else {
      this.state = 'falling';
    }
  }

  update(dt) {
    // Flash decay
    if (this.flashTimer > 0) this.flashTimer -= dt;
    // Glow pulse
    this.glow += this.glowDir * dt * 0.8;
    if (this.glow > 0.7) this.glowDir = -1;
    if (this.glow < 0.3) this.glowDir = 1;

    switch (this.state) {
      case 'falling':
        this.driftPhase += dt * 2;
        this.x += (this.driftX + Math.sin(this.driftPhase) * 10) * dt;
        this.y += this.fallSpeed * dt;
        if (this.y >= this.targetY) {
          this.y = this.targetY;
          this.state = 'grounded';
        }
        break;

      case 'emitting':
        this.emitVY += this.emitGravity * dt;
        this.x += this.emitVX * dt;
        this.y += this.emitVY * dt;
        if (this.emitVY > 0 && this.y >= this.targetY) {
          this.y = this.targetY;
          this.state = 'grounded';
        }
        break;

      case 'grounded':
        this.groundTime += dt * 1000;
        break;

      case 'bouncing':
        // Pop up, arc, then fly to box
        this.bounceVY += this.bounceGravity * dt;
        this.y += this.bounceVY * dt;
        // Once we've peaked and come back down past origin, switch to fly
        if (this.bounceVY > 0 && !this.bouncePeaked) {
          this.bouncePeaked = true;
        }
        if (this.bouncePeaked && this.y >= this.bounceOriginY) {
          this.y = this.bounceOriginY;
          this.state = 'collecting';
        }
        break;

      case 'collecting': {
        if (!this.collectTarget) { this.dead = true; break; }
        const tx = this.collectTarget.x;
        const ty = this.collectTarget.y;
        const d = dist(this.x, this.y, tx, ty);
        if (d < 5) {
          this.dead = true;
          if (this.collectTarget.type === 'box') {
            addPollen(1, 'collected');
            state.pollenBoxWiggle = 0.3;
          }
        } else {
          const speed = this.collectSpeed * dt;
          this.x += (tx - this.x) / d * speed;
          this.y += (ty - this.y) / d * speed;
        }
        break;
      }

      case 'carried':
        if (!this.carriedBy) { this.state = 'grounded'; break; }
        this.x = this.carriedBy.x;
        this.y = this.carriedBy.y - 10;
        break;
    }
  }

  collect(target) {
    if (this.state === 'grounded' || this.state === 'falling' || this.state === 'emitting') {
      this.state = 'bouncing';
      this.collectTarget = target;
      this.bounceOriginY = this.y;
      this.bounceVY = -rand(150, 220);
      this.bouncePeaked = false;
      this.flashTimer = 0.1;
      return true;
    }
    return false;
  }

  render(ctx) {
    if (this.state === 'carried') return; // shown as the snail's pollen tower
    ctx.save();
    const r = CONFIG.POLLEN_RADIUS;

    if (CONFIG.POLLEN_GLOW) {
      ctx.shadowColor = 'rgba(255, 220, 50, ' + this.glow + ')';
      ctx.shadowBlur = 6;
    }

    // White flash on collection click
    if (this.flashTimer > 0) {
      const flashAlpha = clamp(this.flashTimer / 0.1, 0, 1);
      ctx.fillStyle = `rgba(255, 255, 255, ${flashAlpha})`;
      ctx.beginPath();
      ctx.arc(this.x, this.y, r + 3, 0, Math.PI * 2);
      ctx.fill();
    }

    ctx.fillStyle = '#FFD700';
    ctx.beginPath();
    ctx.arc(this.x, this.y, r, 0, Math.PI * 2);
    ctx.fill();

    ctx.shadowBlur = 0;
    ctx.strokeStyle = 'rgba(200, 160, 0, 0.5)';
    ctx.lineWidth = 0.5;
    ctx.stroke();
    ctx.restore();
  }
}
