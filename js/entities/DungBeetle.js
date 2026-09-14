import { CONFIG } from '../config.js';
import { rand, dist, clamp, moveToward, findNearest } from '../utils.js';
import { state } from '../state.js';
import { getUpgradeLevel } from '../economy.js';

// ═══════════════════════════════════════════════════════════════
// ENTITY: DUNG BEETLE
// ═══════════════════════════════════════════════════════════════
export class DungBeetle {
  constructor(startX) {
    this.type = 'beetle';
    this.x = startX;
    this.y = CONFIG.GROUND_Y + rand(15, CONFIG.GROUND_H * 0.5);
    this.direction = startX > CONFIG.CANVAS_W / 2 ? -1 : 1;
    this.state = 'arriving';
    this.target = null;
    this.hitCooldown = 0;
    this.legPhase = rand(0, Math.PI * 2);
    this.bobPhase = rand(0, Math.PI * 2);
    this.dead = false;

    // Ball position (cosmetic, follows beetle)
    this.ball = {
      x: this.x - this.direction * 12,
      y: this.y,
    };

    this.arrivalTargetX = CONFIG.CANVAS_W * rand(0.3, 0.7);
  }

  get speed() {
    return CONFIG.BEETLE_SPEED + getUpgradeLevel('beetle_speed') * 8;
  }

  get damage() {
    return CONFIG.BEETLE_BALL_DAMAGE + getUpgradeLevel('beetle_damage');
  }

  get ballRadius() {
    return clamp(CONFIG.BEETLE_BALL_RADIUS + getUpgradeLevel('beetle_damage'), 5, 12);
  }

  update(dt) {
    this.legPhase += dt * 6;
    this.bobPhase += dt * 2.5;
    if (this.hitCooldown > 0) this.hitCooldown -= dt;

    switch (this.state) {
      case 'arriving':
        moveToward(this, this.arrivalTargetX, this.y, dt, 0.3);
        this.ball.x = this.x + this.direction * 12;
        this.ball.y = this.y;
        if (Math.abs(this.x - this.arrivalTargetX) < 5) {
          this.state = 'patrolling';
        }
        break;

      case 'patrolling':
        // Wander
        this.x += this.direction * this.speed * dt;
        if (this.x > CONFIG.CANVAS_W - 40) this.direction = -1;
        if (this.x < 40) this.direction = 1;

        this.ball.x = this.x + this.direction * (12 + this.ballRadius);
        this.ball.y = this.y;

        // Scan for AFIDs (only after hit cooldown expires)
        if (this.hitCooldown <= 0) {
          this.findAFID();
        }
        break;

      case 'hunting': {
        if (!this.target || this.target.dead || this.target.squished) {
          this.state = 'patrolling';
          this.target = null;
          break;
        }
        this.direction = this.target.x > this.x ? 1 : -1;
        moveToward(this, this.target.x, this.target.y, dt, 0.3);
        this.ball.x = this.x + this.direction * (12 + this.ballRadius);
        this.ball.y = this.y;

        // Ball-AFID collision
        if (dist(this.ball.x, this.ball.y, this.target.x, this.target.y) < this.ballRadius + CONFIG.AFID_BODY_W) {
          this.target.takeDamage(this.damage);
          this.hitCooldown = CONFIG.BEETLE_HIT_COOLDOWN;
          this.target = null;
          this.state = 'patrolling';
        }
        break;
      }
    }
  }

  findAFID() {
    const target = findNearest(state.entities.afids, this.x, this.y,
      CONFIG.BEETLE_DETECT_RANGE, a => !a.squished && !a.dead);
    if (!target) return;
    this.target = target;
    this.state = 'hunting';
  }

  render(ctx) {
    ctx.save();
    const bob = Math.sin(this.bobPhase) * 1;

    // Render ball
    const br = this.ballRadius;
    ctx.save();
    ctx.translate(this.ball.x, this.ball.y + bob * 0.5);

    // Ball shadow
    ctx.fillStyle = 'rgba(0,0,0,0.15)';
    ctx.beginPath();
    ctx.ellipse(0, br * 0.6, br * 1.1, br * 0.3, 0, 0, Math.PI * 2);
    ctx.fill();

    // Ball
    ctx.fillStyle = '#5c3a1e';
    ctx.beginPath();
    ctx.arc(0, 0, br, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = '#3a2210';
    ctx.lineWidth = 1;
    ctx.stroke();

    // Texture specks
    ctx.fillStyle = '#4a2e14';
    for (let i = 0; i < 3; i++) {
      const angle = (i / 3) * Math.PI * 2 + state.time * 0.5;
      ctx.beginPath();
      ctx.arc(Math.cos(angle) * br * 0.4, Math.sin(angle) * br * 0.4, 1, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.restore();

    // Beetle body
    ctx.translate(this.x, this.y + bob);
    const beetleScale = 1.15;
    ctx.scale(this.direction, 1);
    ctx.scale(beetleScale, beetleScale);

    // === LEGS ===
    ctx.lineWidth = 1.5;
    for (let side = -1; side <= 1; side += 2) {
      for (let i = 0; i < 3; i++) {
        const legX = (i - 1) * 5;
        const legMove = Math.sin(this.legPhase + i * 1.5 + side) * 2.5;
        const kneeX = legX + side * 5;
        const kneeY = 5;
        ctx.strokeStyle = '#2a1a08';
        ctx.beginPath();
        ctx.moveTo(legX, side * 4);
        ctx.lineTo(kneeX + legMove * 0.3, side * (4 + kneeY));
        ctx.lineTo(legX + legMove, side * (4 + kneeY + 3));
        ctx.stroke();
        ctx.fillStyle = '#1a1008';
        ctx.beginPath();
        ctx.arc(legX + legMove, side * (4 + kneeY + 3), 0.8, 0, Math.PI * 2);
        ctx.fill();
      }
    }

    // === ABDOMEN ===
    ctx.fillStyle = '#9b7518';
    ctx.beginPath();
    ctx.ellipse(-4, 0, 9, 7, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = '#6a5010';
    ctx.lineWidth = 1.5;
    ctx.stroke();

    ctx.strokeStyle = '#b08820';
    ctx.lineWidth = 1.2;
    ctx.beginPath();
    ctx.moveTo(-4, -7);
    ctx.lineTo(-4, 7);
    ctx.stroke();

    ctx.strokeStyle = 'rgba(255, 220, 120, 0.4)';
    ctx.lineWidth = 2.5;
    ctx.beginPath();
    ctx.arc(-4, 0, 5, -Math.PI * 0.7, -Math.PI * 0.15);
    ctx.stroke();

    // === THORAX ===
    ctx.fillStyle = '#3a2508';
    ctx.beginPath();
    ctx.ellipse(4, 0, 4, 5.5, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = '#2a1a05';
    ctx.lineWidth = 1;
    ctx.stroke();

    // === HEAD ===
    ctx.fillStyle = '#4a3010';
    ctx.beginPath();
    ctx.arc(11, 0, 8, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = '#2a1a05';
    ctx.lineWidth = 1;
    ctx.stroke();

    // === HORNS ===
    ctx.fillStyle = '#3a2508';
    ctx.strokeStyle = '#2a1a05';
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.moveTo(12, -6);
    ctx.lineTo(11, -12);
    ctx.lineTo(15, -10);
    ctx.lineTo(14, -6);
    ctx.closePath();
    ctx.fill();
    ctx.stroke();
    ctx.beginPath();
    ctx.moveTo(12, 6);
    ctx.lineTo(11, 12);
    ctx.lineTo(15, 10);
    ctx.lineTo(14, 6);
    ctx.closePath();
    ctx.fill();
    ctx.stroke();

    // === EYES ===
    ctx.fillStyle = '#f5e6c8';
    ctx.beginPath();
    ctx.ellipse(15, -3.5, 3, 3.5, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.beginPath();
    ctx.ellipse(15, 3.5, 3, 3.5, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = '#2a1a05';
    ctx.lineWidth = 0.7;
    ctx.beginPath();
    ctx.ellipse(15, -3.5, 3, 3.5, 0, 0, Math.PI * 2);
    ctx.stroke();
    ctx.beginPath();
    ctx.ellipse(15, 3.5, 3, 3.5, 0, 0, Math.PI * 2);
    ctx.stroke();

    ctx.fillStyle = '#1a0f05';
    ctx.beginPath();
    ctx.arc(15.5, -3.5, 1.6, 0, Math.PI * 2);
    ctx.fill();
    ctx.beginPath();
    ctx.arc(15.5, 3.5, 1.6, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = '#fff';
    ctx.beginPath();
    ctx.arc(16.2, -4, 0.5, 0, Math.PI * 2);
    ctx.fill();
    ctx.beginPath();
    ctx.arc(16.2, 3, 0.5, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = '#1a0f05';
    ctx.lineWidth = 1.8;
    ctx.beginPath();
    ctx.moveTo(12, -6.5);
    ctx.lineTo(17, -5);
    ctx.stroke();
    ctx.beginPath();
    ctx.moveTo(12, 6.5);
    ctx.lineTo(17, 5);
    ctx.stroke();

    // === MANDIBLES ===
    ctx.strokeStyle = '#2a1a05';
    ctx.lineWidth = 1.8;
    ctx.beginPath();
    ctx.moveTo(18, -2);
    ctx.quadraticCurveTo(22, -3.5, 21, -0.5);
    ctx.stroke();
    ctx.beginPath();
    ctx.moveTo(18, 2);
    ctx.quadraticCurveTo(22, 3.5, 21, 0.5);
    ctx.stroke();

    ctx.restore();
  }
}
