import { CONFIG } from '../config.js';
import { rand, randInt, dist } from '../utils.js';
import { state } from '../state.js';

// ═══════════════════════════════════════════════════════════════
// ENTITY: DUNG
// ═══════════════════════════════════════════════════════════════
export class Dung {
  constructor(x, y) {
    this.type = 'dung';
    this.x = x;
    this.y = y;
    this.dead = false;
    // Cluster of 2-3 small lumps for visual variety
    this.lumps = [];
    const lumpCount = randInt(2, 3);
    for (let i = 0; i < lumpCount; i++) {
      this.lumps.push({
        dx: rand(-4, 4),
        dy: rand(-3, 3),
        r: rand(2.5, 4.5),
        shade: rand(0.8, 1.0), // brightness multiplier
      });
    }
  }

  hitTest(px, py) {
    return dist(px, py, this.x, this.y) <= CONFIG.DUNG_HIT_RADIUS;
  }

  update(dt) {
    // Dung is static — no update needed
  }

  render(ctx) {
    ctx.save();
    for (const lump of this.lumps) {
      const base = Math.round(90 * lump.shade);
      const g = Math.round(60 * lump.shade);
      ctx.fillStyle = `rgb(${base}, ${g}, 20)`;
      ctx.beginPath();
      ctx.arc(this.x + lump.dx, this.y + lump.dy, lump.r, 0, Math.PI * 2);
      ctx.fill();
      ctx.strokeStyle = `rgba(40, 25, 5, 0.4)`;
      ctx.lineWidth = 0.5;
      ctx.stroke();
    }

    // Charge indicator (rendered by input handler via state)
    if (state.chargingDung === this && state.chargeProgress > 0) {
      const progress = state.chargeProgress;
      const radius = CONFIG.DUNG_HIT_RADIUS + 4;
      ctx.strokeStyle = 'rgba(255, 255, 255, 0.7)';
      ctx.lineWidth = 2.5;
      ctx.beginPath();
      ctx.arc(this.x, this.y, radius, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * progress);
      ctx.stroke();
      // Inner fill glow
      ctx.fillStyle = `rgba(255, 255, 255, ${0.1 * progress})`;
      ctx.beginPath();
      ctx.arc(this.x, this.y, radius - 1, 0, Math.PI * 2);
      ctx.fill();
    }

    ctx.restore();
  }
}
