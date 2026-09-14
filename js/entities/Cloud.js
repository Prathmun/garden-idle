import { CONFIG } from '../config.js';
import { rand } from '../utils.js';

// ═══════════════════════════════════════════════════════════════
// ENTITY: CLOUD
// ═══════════════════════════════════════════════════════════════
export class Cloud {
  constructor() {
    this.x = -100;
    this.y = rand(30, CONFIG.GROUND_Y * 0.4);
    this.speed = rand(10, 25);
    this.scale = rand(0.5, 1.2);
    this.alpha = rand(0.2, 0.5);
  }

  update(dt) {
    this.x += this.speed * dt;
    return this.x < CONFIG.CANVAS_W + 100;
  }

  render(ctx) {
    ctx.save();
    ctx.globalAlpha = this.alpha;
    ctx.fillStyle = '#fff';
    ctx.translate(this.x, this.y);
    ctx.scale(this.scale, this.scale);
    ctx.beginPath();
    ctx.arc(0, 0, 20, 0, Math.PI * 2);
    ctx.arc(18, -5, 15, 0, Math.PI * 2);
    ctx.arc(-15, 2, 14, 0, Math.PI * 2);
    ctx.arc(8, 8, 12, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
  }
}
