import { CONFIG } from '../config.js';
import { rand, dist, clamp, pointInCircle, randFrom, moveToward, findNearest } from '../utils.js';
import { state } from '../state.js';
import { getUpgradeLevel } from '../economy.js';
import { logEconomy } from '../logging.js';

// ═══════════════════════════════════════════════════════════════
// ENTITY: AFID (Artificial Flower Inevitable Destroyer)
// ═══════════════════════════════════════════════════════════════
export class Afid {
  constructor() {
    this.type = 'afid';

    // HP scales with Petal Count upgrade level (better nutrition = stronger AFIDs)
    this.maxHp = Math.min(4, 1 + getUpgradeLevel('petal_count'));
    this.hp = this.maxHp;

    // Spawn from left or right edge
    this.fromRight = Math.random() > 0.5;
    this.x = this.fromRight ? CONFIG.CANVAS_W + 20 : -20;
    this.y = CONFIG.GROUND_Y + rand(10, CONFIG.GROUND_H * 0.7);
    this.speed = rand(...CONFIG.AFID_SPEED);

    this.state = 'entering';
    this.target = null;
    this.bites = 0;
    this.biteCooldown = 0;

    // Animation
    this.legPhase = rand(0, Math.PI * 2);
    this.bobPhase = rand(0, Math.PI * 2);

    this.dead = false;
    this.squished = false;
    this.squishTime = 0;
    this.flashTimer = 0;
  }

  get bodyW() {
    return CONFIG.AFID_BODY_W * (1 + this.bites * 0.25);
  }

  update(dt) {
    this.legPhase += dt * 8;
    this.bobPhase += dt * 3;
    if (this.flashTimer > 0) this.flashTimer -= dt;

    if (this.squished) {
      this.squishTime += dt;
      if (this.squishTime > 0.4) this.dead = true;
      return;
    }

    switch (this.state) {
      case 'entering':
        this.pickTarget();
        break;

      case 'seeking_pollen': {
        if (!this.target || this.target.dead || this.target.state !== 'grounded') {
          this.pickTarget();
          break;
        }
        moveToward(this, this.target.x, this.target.y, dt);
        if (dist(this.x, this.y, this.target.x, this.target.y) < 8) {
          this.state = 'eating';
          this.biteCooldown = CONFIG.AFID_BITE_TIME;
        }
        break;
      }

      case 'seeking_flower': {
        if (!this.target || this.target.dead || this.target.state === 'dying') {
          this.pickTarget();
          break;
        }
        // Move to flower base
        moveToward(this, this.target.x, this.target.y, dt);
        if (dist(this.x, this.y, this.target.x, this.target.y) < 12) {
          this.state = 'eating';
          this.biteCooldown = CONFIG.AFID_BITE_TIME;
        }
        break;
      }

      case 'eating':
        this.biteCooldown -= dt * 1000;
        if (this.biteCooldown <= 0) {
          this.bite();
        }
        break;

      case 'leaving': {
        const exitX = this.fromRight ? CONFIG.CANVAS_W + 60 : -60;
        moveToward(this, exitX, this.y, dt);
        if (this.x < -30 || this.x > CONFIG.CANVAS_W + 30) {
          this.dead = true;
        }
        break;
      }
    }
  }

  pickTarget() {
    if (this.bites >= CONFIG.AFID_BITES) {
      this.state = 'leaving';
      return;
    }

    // Check for nearby ground pollen first
    const nearPollen = findNearest(state.entities.pollen, this.x, this.y,
      CONFIG.AFID_POLLEN_DETECT_RANGE, p => p.state === 'grounded');

    if (nearPollen) {
      this.target = nearPollen;
      this.state = 'seeking_pollen';
      return;
    }

    // Target flowers
    const flowers = state.entities.flowers.filter(
      f => f.state === 'mature' || f.state === 'maturing' || f.state === 'growing'
    );

    if (flowers.length === 0) {
      // Check for any ground pollen at all
      const anyPollen = findNearest(state.entities.pollen, this.x, this.y,
        Infinity, p => p.state === 'grounded');
      if (anyPollen) {
        this.target = anyPollen;
        this.state = 'seeking_pollen';
      } else {
        this.state = 'leaving';
      }
      return;
    }

    // Pick from 3 closest flowers
    flowers.sort((a, b) => dist(this.x, this.y, a.x, a.y) - dist(this.x, this.y, b.x, b.y));
    const candidates = flowers.slice(0, CONFIG.AFID_TARGET_COUNT);
    this.target = randFrom(candidates);
    this.state = 'seeking_flower';
  }

  bite() {
    this.bites++;
    this.biteCooldown = CONFIG.AFID_BITE_TIME;

    if (this.state === 'eating' && this.target) {
      if (this.target.type === 'pollen' && this.target.state === 'grounded') {
        this.target.dead = true;
        logEconomy('eaten', 1, 'afid-pollen');
      } else if (this.target.type === 'flower') {
        this.target.removePetal('afid');
        this.target.shakeAmount = 5;
      }
    }

    if (this.bites >= CONFIG.AFID_BITES) {
      this.state = 'leaving';
    } else if (this.target && !this.target.dead && this.target.state !== 'dying') {
      // Stay on current target if it's still alive
      this.state = 'eating';
      this.biteCooldown = CONFIG.AFID_BITE_TIME;
    } else {
      // Target gone — find a new one
      this.pickTarget();
    }
  }

  takeDamage(amount) {
    this.hp -= amount;
    this.flashTimer = 0.12;
    if (this.hp <= 0) {
      this.squished = true;
      this.squishTime = 0;
      state.afidKills = (state.afidKills || 0) + 1;
    }
  }

  hitTest(px, py) {
    return pointInCircle(px, py, this.x, this.y, this.bodyW + 5);
  }

  render(ctx) {
    ctx.save();
    ctx.translate(this.x, this.y + Math.sin(this.bobPhase) * 1.5);

    if (this.squished) {
      // Spark-and-collapse death animation
      const t = this.squishTime / 0.4;
      ctx.scale(1, Math.max(0.1, 1 - t * 0.9));
      ctx.globalAlpha = 1 - t;
      // Sparks
      if (t < 0.7) {
        ctx.fillStyle = '#ffcc00';
        for (let s = 0; s < 4; s++) {
          const angle = (s / 4) * Math.PI * 2 + t * 5;
          const sparkDist = 8 + t * 20;
          ctx.beginPath();
          ctx.arc(Math.cos(angle) * sparkDist, Math.sin(angle) * sparkDist, 1.5 - t, 0, Math.PI * 2);
          ctx.fill();
        }
      }
    }

    const bw = this.bodyW;
    const bh = CONFIG.AFID_BODY_H;

    // Angular jointed legs
    ctx.strokeStyle = '#6b2a12';
    ctx.lineWidth = 1.5;
    for (let i = -1; i <= 1; i++) {
      const legX = i * bw * 0.5;
      const legMove = Math.sin(this.legPhase + i * 1.2) * 2;
      const kneeX = legX + legMove * 0.5;
      const kneeY = bh * 0.5;
      ctx.beginPath();
      ctx.moveTo(legX, 0);
      ctx.lineTo(kneeX + legMove * 0.3, kneeY); // upper segment
      ctx.lineTo(legX + legMove, bh + 3);         // lower segment
      ctx.stroke();
    }

    // Body — burnt orange mechanical shell
    ctx.fillStyle = '#c45c2c';
    ctx.beginPath();
    ctx.ellipse(0, 0, bw, bh, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = '#8b3a1a';
    ctx.lineWidth = 1.2;
    ctx.stroke();

    // Plate seam lines — divide body into quadrants
    ctx.save();
    ctx.beginPath();
    ctx.ellipse(0, 0, bw, bh, 0, 0, Math.PI * 2);
    ctx.clip();
    ctx.strokeStyle = '#8b3a1a';
    ctx.lineWidth = 0.8;
    // Vertical seam
    ctx.beginPath();
    ctx.moveTo(0, -bh);
    ctx.lineTo(0, bh);
    ctx.stroke();
    // Horizontal seam
    ctx.beginPath();
    ctx.moveTo(-bw, 0);
    ctx.lineTo(bw, 0);
    ctx.stroke();
    // Bolts at seam intersections (where plates meet the edge)
    ctx.fillStyle = '#5a2010';
    const bolts = [
      [0, -bh * 0.7],  [0, bh * 0.7],   // top/bottom of vertical seam
      [-bw * 0.7, 0],   [bw * 0.7, 0],   // left/right of horizontal seam
    ];
    for (const [bx, by] of bolts) {
      ctx.beginPath();
      ctx.arc(bx, by, 1.2, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.restore();

    // Stiff antennae with sensor bulbs
    ctx.strokeStyle = '#6b2a12';
    ctx.lineWidth = 1.5;
    const antWobble = Math.sin(this.legPhase * 0.7) * 1; // stiffer movement
    ctx.beginPath();
    ctx.moveTo(-bw * 0.3, -bh);
    ctx.lineTo(-bw * 0.5 + antWobble, -bh - 9);
    ctx.moveTo(bw * 0.3, -bh);
    ctx.lineTo(bw * 0.5 - antWobble, -bh - 9);
    ctx.stroke();

    // Sensor bulbs (larger than organic tips)
    ctx.fillStyle = '#d44a20';
    ctx.beginPath();
    ctx.arc(-bw * 0.5 + antWobble, -bh - 9, 2.2, 0, Math.PI * 2);
    ctx.fill();
    ctx.beginPath();
    ctx.arc(bw * 0.5 - antWobble, -bh - 9, 2.2, 0, Math.PI * 2);
    ctx.fill();
    // Sensor glow
    ctx.fillStyle = 'rgba(255,120,40,0.4)';
    ctx.beginPath();
    ctx.arc(-bw * 0.5 + antWobble, -bh - 9, 3, 0, Math.PI * 2);
    ctx.arc(bw * 0.5 - antWobble, -bh - 9, 3, 0, Math.PI * 2);
    ctx.fill();

    // Flash on hit — orange-white for mechanical
    if (this.flashTimer > 0) {
      ctx.fillStyle = `rgba(255, 180, 80, ${clamp(this.flashTimer / 0.12, 0, 0.6)})`;
      ctx.beginPath();
      ctx.ellipse(0, 0, bw, bh, 0, 0, Math.PI * 2);
      ctx.fill();
    }

    // HP indicator (if multi-hit)
    if (this.maxHp > 1 && !this.squished) {
      ctx.fillStyle = 'rgba(255,255,255,0.8)';
      ctx.font = '8px monospace';
      ctx.textAlign = 'center';
      ctx.fillText(this.hp + '', 0, -bh - 14);
    }

    ctx.restore();
  }
}
