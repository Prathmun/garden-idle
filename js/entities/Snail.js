import { CONFIG } from '../config.js';
import { rand, dist, moveToward, findNearest } from '../utils.js';
import { state } from '../state.js';
import { addPollen, getUpgradeLevel } from '../economy.js';

// ═══════════════════════════════════════════════════════════════
// ENTITY: SNAIL
// ═══════════════════════════════════════════════════════════════
export class Snail {
  constructor(x) {
    this.type = 'snail';
    this.x = x;
    this.y = CONFIG.GROUND_Y + 20;
    this.state = 'idle';
    this.target = null;
    this.carrying = 0;
    this.capacity = CONFIG.SNAIL_CAPACITY + getUpgradeLevel('snail_capacity');
    this.speed = CONFIG.SNAIL_SPEED * (1 + getUpgradeLevel('snail_speed') * 0.3);
    this.direction = 1; // 1=right, -1=left
    this.bobPhase = rand(0, Math.PI * 2);
    this.eyePhase = rand(0, Math.PI * 2);
    this.idleTimer = 0;
    this.dead = false;
  }

  update(dt) {
    this.bobPhase += dt * 2;
    this.eyePhase += dt * 1.5;
    this.capacity = CONFIG.SNAIL_CAPACITY + getUpgradeLevel('snail_capacity');
    this.speed = CONFIG.SNAIL_SPEED * (1 + getUpgradeLevel('snail_speed') * 0.3);

    switch (this.state) {
      case 'idle':
        this.idleTimer += dt * 1000;
        if (this.idleTimer > 200) {
          this.idleTimer = 0;
          this.findPollen();
        }
        break;

      case 'seeking': {
        if (!this.target || this.target.dead || this.target.state !== 'grounded') {
          this.state = 'idle';
          this.target = null;
          break;
        }
        this.direction = this.target.x > this.x ? 1 : -1;
        moveToward(this, this.target.x, this.target.y, dt, 0.3);
        if (dist(this.x, this.y, this.target.x, this.target.y) < 8) {
          this.pickUp();
        }
        break;
      }

      case 'carrying': {
        // Head to pollen box
        const boxX = CONFIG.BOX_X + CONFIG.BOX_W / 2;
        const boxY = CONFIG.BOX_Y;
        this.direction = boxX > this.x ? 1 : -1;
        moveToward(this, boxX, boxY, dt, 0.3);
        if (dist(this.x, this.y, boxX, boxY) < 15) {
          this.deposit();
        }
        break;
      }
    }
  }

  findPollen() {
    const target = findNearest(state.entities.pollen, this.x, this.y,
      CONFIG.SNAIL_DETECT_RANGE, p => p.state === 'grounded');
    if (!target) return;
    this.target = target;
    this.state = 'seeking';
  }

  pickUp() {
    if (this.target && this.target.state === 'grounded') {
      this.target.state = 'carried';
      this.target.carriedBy = this;
      this.carrying++;
      if (this.carrying >= this.capacity) {
        this.state = 'carrying';
      } else {
        this.state = 'idle'; // look for more
        this.idleTimer = 0;
      }
    }
  }

  deposit() {
    // Deposit all carried pollen
    const carried = state.entities.pollen.filter(p => p.carriedBy === this);
    for (const p of carried) {
      p.dead = true;
      addPollen(1, 'snail');
    }
    state.pollenBoxWiggle = 0.3;
    this.carrying = 0;
    this.state = 'idle';
    this.target = null;
    this.idleTimer = 0;
  }

  render(ctx) {
    ctx.save();
    const bob = Math.sin(this.bobPhase) * 1;
    ctx.translate(this.x, this.y + bob);
    ctx.scale(this.direction, 1);

    // Shell
    ctx.fillStyle = '#c4956a';
    ctx.strokeStyle = '#8b6b4a';
    ctx.lineWidth = 1.5;

    // Spiral shell using arcs
    ctx.beginPath();
    ctx.arc(0, -6, 10, 0, Math.PI * 2);
    ctx.fill();
    ctx.stroke();

    // Shell spiral lines
    ctx.strokeStyle = '#a07850';
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.arc(-1, -7, 6, 0.5, Math.PI * 1.8);
    ctx.stroke();
    ctx.beginPath();
    ctx.arc(-1, -7, 3, 0.5, Math.PI * 1.5);
    ctx.stroke();

    // Body
    ctx.fillStyle = '#d4b896';
    ctx.beginPath();
    ctx.ellipse(8, 0, 10, 5, 0, 0, Math.PI * 2);
    ctx.fill();

    // Head
    ctx.fillStyle = '#c4a882';
    ctx.beginPath();
    ctx.arc(16, -2, 4, 0, Math.PI * 2);
    ctx.fill();

    // Eyestalks
    const eyeWobble = Math.sin(this.eyePhase) * 1;
    ctx.strokeStyle = '#b09070';
    ctx.lineWidth = 1.5;
    ctx.beginPath();
    ctx.moveTo(15, -4);
    ctx.lineTo(13 + eyeWobble, -12);
    ctx.moveTo(18, -4);
    ctx.lineTo(20 + eyeWobble, -12);
    ctx.stroke();

    // Eyes
    ctx.fillStyle = '#333';
    ctx.beginPath();
    ctx.arc(13 + eyeWobble, -12, 1.5, 0, Math.PI * 2);
    ctx.arc(20 + eyeWobble, -12, 1.5, 0, Math.PI * 2);
    ctx.fill();

    // Carried pollen indicator
    if (this.carrying > 0) {
      ctx.fillStyle = '#FFD700';
      ctx.shadowColor = 'rgba(255,220,50,0.5)';
      ctx.shadowBlur = 4;
      ctx.beginPath();
      ctx.arc(0, -18, 3, 0, Math.PI * 2);
      ctx.fill();
      ctx.shadowBlur = 0;
    }

    ctx.restore();
  }
}
