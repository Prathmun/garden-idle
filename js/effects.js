import { CONFIG } from './config.js';
import { rand } from './utils.js';

// ═══════════════════════════════════════════════════════════════
// SNAIL TURN-IN CRIT — when a deposit carries a distance bonus, a brief burst
// of shell-coloured sparks at the box and a floating "+gain ×mult". Grows with
// the bands crossed that trip. He works in the background all game, so it stays
// short and small. Not saved: effects are purely visual.
// ═══════════════════════════════════════════════════════════════
export const effects = [];

const SPARK_COLORS = ['#B8E4CC', '#E8C49A', '#E87BA0', '#8FBDD4']; // V1.1 opalescent shell
const GAIN_COLOR = '#FFE082';  // pollen gold, same as the box count
const MULT_COLOR = '#F7B3CB';  // light shell rose
const OUTLINE = 'rgba(60,40,20,0.75)';

const fmt = n => {
  const r = Math.round(n * 10) / 10;
  return Number.isInteger(r) ? String(r) : r.toFixed(1);
};

// Size of the effect for a trip that crossed `bands` band lines (1+)
export function critScale(bands) {
  return {
    sparks: 3 + 2 * bands,
    ring: 10 + 5 * bands,           // px, burst ring max radius
    font: 10 + bands,               // px
    duration: 0.9 + 0.1 * bands,    // s
  };
}

export function spawnTurnInCrit(gain, mult, bands) {
  if (!(bands > 0) || !(mult > 1)) return null; // ×1 deposits play nothing
  const s = critScale(bands);
  const cx = CONFIG.BOX_X + CONFIG.BOX_W / 2;
  const cy = CONFIG.BOX_Y - 6;
  const sparks = [];
  for (let i = 0; i < s.sparks; i++) {
    const a = -Math.PI * (0.1 + 0.8 * (i + rand(0.2, 0.8)) / s.sparks); // upward fan
    const v = rand(35, 55) + 8 * bands;
    sparks.push({ vx: Math.cos(a) * v, vy: Math.sin(a) * v, color: SPARK_COLORS[i % SPARK_COLORS.length] });
  }
  const fx = { kind: 'turnInCrit', t: 0, cx, cy, bands, gain, mult, text: `+${fmt(gain)} ×${mult.toFixed(1)}`, ...s, sparkList: sparks };
  effects.push(fx);
  return fx;
}

export function updateEffects(dt) {
  for (const fx of effects) fx.t += dt;
  for (let i = effects.length - 1; i >= 0; i--) {
    if (effects[i].t >= effects[i].duration) effects.splice(i, 1);
  }
}

export function renderEffects(ctx) {
  for (const fx of effects) {
    const p = fx.t / fx.duration;
    ctx.save();

    // Burst ring — first 40% of the effect
    const rp = Math.min(1, fx.t / (fx.duration * 0.4));
    if (rp < 1) {
      ctx.strokeStyle = `rgba(232,123,160,${0.7 * (1 - rp)})`;
      ctx.lineWidth = 1.5;
      ctx.beginPath(); ctx.arc(fx.cx, fx.cy, fx.ring * (0.3 + 0.7 * rp), 0, Math.PI * 2); ctx.stroke();
    }

    // Sparks — fly out and fade over the first 60%
    const sp = Math.min(1, fx.t / (fx.duration * 0.6));
    if (sp < 1) {
      ctx.globalAlpha = 1 - sp;
      for (const s of fx.sparkList) {
        const x = fx.cx + s.vx * fx.t;
        const y = fx.cy + s.vy * fx.t + 40 * fx.t * fx.t; // a little gravity
        ctx.fillStyle = s.color;
        ctx.beginPath(); ctx.arc(x, y, 1.8, 0, Math.PI * 2); ctx.fill();
      }
      ctx.globalAlpha = 1;
    }

    // Floating "+gain ×mult" — rises, holds, fades in the last 40%
    const alpha = p < 0.6 ? 1 : 1 - (p - 0.6) / 0.4;
    const ty = fx.cy - 14 - 20 * Math.min(1, p * 1.6);
    ctx.globalAlpha = Math.max(0, alpha);
    ctx.font = `bold ${fx.font}px monospace`;
    ctx.textAlign = 'left';
    ctx.lineWidth = 3;
    ctx.strokeStyle = OUTLINE;
    const [gainText, multText] = fx.text.split(' ');
    const gw = ctx.measureText(gainText + ' ').width;
    const total = gw + ctx.measureText(multText).width;
    const x0 = Math.max(2, fx.cx - total / 2);
    ctx.strokeText(gainText, x0, ty); ctx.fillStyle = GAIN_COLOR; ctx.fillText(gainText, x0, ty);
    ctx.strokeText(multText, x0 + gw, ty); ctx.fillStyle = MULT_COLOR; ctx.fillText(multText, x0 + gw, ty);

    ctx.restore();
  }
}
