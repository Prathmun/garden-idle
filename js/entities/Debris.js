import { rand } from '../utils.js';

// ═══════════════════════════════════════════════════════════════
// ENTITY: DEBRIS
// ═══════════════════════════════════════════════════════════════
export class Debris {
  constructor(x, y, kind, scale) {
    this.type = 'debris';
    this.x = x;
    this.y = y;
    this.kind = kind; // 'stem', 'leaf', 'center'
    this.scale = scale || 1;
    this.vx = rand(-30, 30);
    this.vy = rand(-40, 10);
    this.gravity = 120;
    this.rotation = rand(0, Math.PI * 2);
    this.rotSpeed = rand(-3, 3);
    this.alpha = 1;
    this.fadeSpeed = rand(1.2, 2.0);
    this.dead = false;
  }

  update(dt) {
    this.x += this.vx * dt;
    this.vy += this.gravity * dt;
    this.y += this.vy * dt;
    this.rotation += this.rotSpeed * dt;
    this.alpha -= this.fadeSpeed * dt;
    if (this.alpha <= 0) this.dead = true;
  }

  render(ctx) {
    ctx.save();
    ctx.globalAlpha = Math.max(0, this.alpha);
    ctx.translate(this.x, this.y);
    ctx.rotate(this.rotation);
    ctx.scale(this.scale, this.scale);

    switch (this.kind) {
      case 'stem':
        ctx.strokeStyle = '#228B22';
        ctx.lineWidth = 3;
        ctx.beginPath();
        ctx.moveTo(-5, 0);
        ctx.lineTo(5, 0);
        ctx.stroke();
        break;
      case 'leaf':
        ctx.fillStyle = '#228B22';
        ctx.beginPath();
        ctx.ellipse(0, 0, 5, 3, 0, 0, Math.PI * 2);
        ctx.fill();
        break;
      case 'center':
        ctx.fillStyle = '#8B6914';
        ctx.beginPath();
        ctx.arc(0, 0, 5, 0, Math.PI * 2);
        ctx.fill();
        break;
    }

    ctx.restore();
  }
}
