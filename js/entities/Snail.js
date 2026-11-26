import { CONFIG } from '../config.js';
import { rand, dist, moveToward, findNearest } from '../utils.js';
import { state } from '../state.js';
import { addPollen, getUpgradeLevel, getSnailStepValue, roundPollen } from '../economy.js';
import { spawnTurnInCrit } from '../effects.js';

// ═══════════════════════════════════════════════════════════════
// HOMESICKNESS — the snail's charge is the farthest he's strayed from the
// pollen box this trip (a left-to-right high-water mark; walking home never
// raises it), counted in bands of the field. Each Homesick Heart level unlocks
// one band. At deposit the whole pack gets the multiplier, then charge resets.
// ═══════════════════════════════════════════════════════════════
export const SNAIL_BOX_CX = CONFIG.BOX_X + CONFIG.BOX_W / 2;
export const SNAIL_REACH = CONFIG.CANVAS_W - CONFIG.SNAIL_BAND_REACH_MARGIN - SNAIL_BOX_CX;
export const SNAIL_BAND = SNAIL_REACH / CONFIG.SNAIL_BANDS;

// His house is the pollen box. He waits just beside it when there's nothing to
// fetch — it's where he feels safe.
export const SNAIL_HOME_X = CONFIG.BOX_X + CONFIG.BOX_W + CONFIG.SNAIL_HOME_OFFSET;
export const SNAIL_HOME_Y = CONFIG.GROUND_Y + 20;

// Fetch range: px right of the box centre he'll go for pollen. Starts at
// SNAIL_START_BANDS bands, +1 band per Homesick Heart level. Once that covers
// every band the limit is lifted, so the last level reaches the true edge.
export function snailFetchRange(rangeLevel) {
  const bands = CONFIG.SNAIL_START_BANDS + rangeLevel;
  return bands >= CONFIG.SNAIL_BANDS ? Infinity : bands * SNAIL_BAND;
}

// Upgraded look — opalescent palette. The bright shell is concordant with the charge mechanic.
const SHELL = { seafoam: '#B8E4CC', peach: '#E8C49A', rose: '#E87BA0', ice: '#8FBDD4', teal: '#3A5C5E' };
const CHARGE_RGB = [215, 228, 255]; // Moonlight
const chargeRGBA = a => `rgba(${CHARGE_RGB[0]},${CHARGE_RGB[1]},${CHARGE_RGB[2]},${a})`;

// Spiral path the charge fills along, in unit coords (shell radius = 1)
const SPIRAL_PTS = (() => {
  const pts = [], T = 3.4 * Math.PI;
  for (let th = 0; th <= T; th += 0.06) {
    const r = 0.08 + (0.82 - 0.08) * (th / T);
    pts.push([-0.08 + Math.cos(th + 0.8) * r, -0.08 + Math.sin(th + 0.8) * r]);
  }
  return pts;
})();

function grainDot(ctx, x, y, r, glow) {
  if (glow > 0) { ctx.shadowColor = `rgba(255,220,50,${glow})`; ctx.shadowBlur = r * 2.2; }
  ctx.fillStyle = '#FFD700';
  ctx.beginPath(); ctx.arc(x, y, r, 0, Math.PI * 2); ctx.fill();
  ctx.shadowBlur = 0;
  ctx.strokeStyle = 'rgba(200,160,0,0.6)'; ctx.lineWidth = Math.max(0.5, r * 0.18); ctx.stroke();
}

function chargeDot(ctx, x, y, r, glow) {
  if (glow > 0) { ctx.shadowColor = chargeRGBA(glow); ctx.shadowBlur = r * 2.2; }
  ctx.fillStyle = chargeRGBA(1);
  ctx.beginPath(); ctx.arc(x, y, r, 0, Math.PI * 2); ctx.fill();
  ctx.shadowBlur = 0;
  ctx.strokeStyle = 'rgba(118,125,140,0.7)'; ctx.lineWidth = Math.max(0.5, r * 0.18); ctx.stroke();
}

// Banded opalescent shell
function drawOpalShell(ctx, R) {
  ctx.fillStyle = SHELL.seafoam;
  ctx.beginPath(); ctx.arc(0, 0, R, 0, Math.PI * 2); ctx.fill();
  const bands = [
    { r: 0.72, c: SHELL.peach, a0: 0.35, a1: 5.9 },
    { r: 0.50, c: SHELL.ice,   a0: 0.65, a1: 5.5 },
    { r: 0.30, c: SHELL.peach, a0: 0.45, a1: 5.1 },
  ];
  ctx.lineCap = 'round';
  for (const b of bands) {
    ctx.strokeStyle = b.c; ctx.lineWidth = R * 0.17;
    ctx.beginPath(); ctx.arc(-R * 0.08, -R * 0.08, R * b.r, b.a0, b.a1); ctx.stroke();
  }
  ctx.lineCap = 'butt';
  ctx.strokeStyle = SHELL.teal; ctx.lineWidth = Math.max(1, R * 0.11);
  ctx.beginPath(); ctx.arc(0, 0, R, 0, Math.PI * 2); ctx.stroke();
  ctx.fillStyle = SHELL.rose;
  ctx.beginPath(); ctx.arc(-R * 0.08, -R * 0.08, R * 0.14, 0, Math.PI * 2); ctx.fill();
}

// Charge meter: moonlight spiral that fills with charge, pulsing at max
function drawChargeSpiral(ctx, R, t, fill) {
  if (fill <= 0.001) return;
  const isMax = fill >= 0.999, lots = fill >= 0.65;
  const last = Math.max(1, Math.floor(SPIRAL_PTS.length * fill));
  const pulse = isMax ? 0.6 + 0.4 * Math.sin(t * 5) : 0.85;
  ctx.strokeStyle = chargeRGBA(pulse); ctx.lineWidth = R * 0.09; ctx.lineCap = 'round';
  ctx.shadowColor = chargeRGBA(0.6); ctx.shadowBlur = R * 0.12;
  ctx.beginPath();
  for (let i = 0; i < last; i++) {
    const [x, y] = SPIRAL_PTS[i];
    if (i === 0) ctx.moveTo(x * R, y * R); else ctx.lineTo(x * R, y * R);
  }
  ctx.stroke(); ctx.shadowBlur = 0; ctx.lineCap = 'butt';
  const [lx, ly] = SPIRAL_PTS[last - 1];
  chargeDot(ctx, lx * R, ly * R, R * 0.09, 0.6);
  if (lots && !isMax) {
    const pi = Math.floor(((t % 2.2) / 2.2) * last);
    const [px, py] = SPIRAL_PTS[Math.min(pi, last - 1)];
    ctx.fillStyle = 'rgba(255,255,255,0.8)';
    ctx.beginPath(); ctx.arc(px * R, py * R, R * 0.07, 0, Math.PI * 2); ctx.fill();
  }
}

// ═══════════════════════════════════════════════════════════════
// ENTITY: SNAIL
// ═══════════════════════════════════════════════════════════════
export class Snail {
  constructor(x) {
    this.type = 'snail';
    this.x = x;
    this.y = SNAIL_HOME_Y;
    this.state = 'idle';
    this.target = null;
    this.carrying = 0;
    this.capacity = CONFIG.SNAIL_CAPACITY + getUpgradeLevel('snail_capacity');
    this.speed = CONFIG.SNAIL_SPEED * (1 + getUpgradeLevel('snail_speed') * 0.3);
    this.direction = 1; // 1=right, -1=left
    this.bobPhase = rand(0, Math.PI * 2);
    this.eyePhase = rand(0, Math.PI * 2);
    this.idleTimer = 0;
    this.peak = 0; // homesickness: farthest px right of the box this trip
    this.dead = false;
  }

  rangeLevel() { return getUpgradeLevel('snail_range'); }
  chargeSteps() { return Math.min(this.rangeLevel(), Math.floor(this.peak / SNAIL_BAND)); }
  multiplier() { return 1 + this.chargeSteps() * getSnailStepValue(); }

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
        // Nothing to do — head back to his house and wait there
        if (this.state === 'idle' && this.carrying === 0) {
          const dx = SNAIL_HOME_X - this.x;
          if (Math.abs(dx) > 2) {
            this.direction = dx > 0 ? 1 : -1;
            moveToward(this, SNAIL_HOME_X, SNAIL_HOME_Y, dt, 0.3);
          }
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

    // Homesickness high-water mark — the walk home never raises it
    this.peak = Math.max(this.peak, this.x - SNAIL_BOX_CX);
  }

  fetchRange() { return snailFetchRange(this.rangeLevel()); }
  inRange(p) { return p.x - SNAIL_BOX_CX < this.fetchRange(); }

  findPollen() {
    const target = findNearest(state.entities.pollen, this.x, this.y,
      CONFIG.SNAIL_DETECT_RANGE, p => p.state === 'grounded' && this.inRange(p));
    if (!target) {
      // Nothing left to fetch — go home with what he has
      if (this.carrying > 0) this.state = 'carrying';
      return;
    }
    this.target = target;
    this.state = 'seeking';
  }

  // He always collects to pack size. The old rule (charge past the threshold
  // sends him home early) is kept behind CONFIG.SNAIL_CHARGE_SENDS_HOME.
  shouldHeadHome() {
    if (this.carrying >= this.capacity) return true;
    if (CONFIG.SNAIL_CHARGE_SENDS_HOME && this.carrying > 0) {
      const lvl = this.rangeLevel();
      return lvl > 0 && this.chargeSteps() >= Math.max(1, Math.ceil(lvl * CONFIG.SNAIL_RETURN_THRESHOLD));
    }
    return false;
  }

  pickUp() {
    if (this.target && this.target.state === 'grounded') {
      this.target.state = 'carried';
      this.target.carriedBy = this;
      this.carrying++;
      if (this.shouldHeadHome()) {
        this.state = 'carrying';
      } else {
        this.state = 'idle'; // look for more
        this.idleTimer = 0;
      }
    }
  }

  deposit() {
    // Deposit all carried pollen — the whole pack gets the homesickness multiplier
    const carried = state.entities.pollen.filter(p => p.carriedBy === this && !p.dead);
    for (const p of carried) p.dead = true;
    if (carried.length > 0) {
      // Pays to one decimal — the bonus always counts. Per-band values are exact
      // tenths and pack size is whole, so rounding here loses nothing.
      const mult = this.multiplier();
      const bands = this.chargeSteps();
      const amount = roundPollen(carried.length * mult);
      addPollen(amount, 'snail');
      if (bands > 0) spawnTurnInCrit(roundPollen(amount - carried.length), mult, bands);
    }
    state.pollenBoxWiggle = 0.3;
    this.carrying = 0;
    this.peak = 0; // charge resets on deposit
    this.state = 'idle';
    this.target = null;
    this.idleTimer = 0;
  }

  render(ctx) {
    ctx.save();
    const bob = Math.sin(this.bobPhase) * 1;
    ctx.translate(this.x, this.y + bob);
    ctx.scale(this.direction, 1);
    const t = state.time;
    const lvl = this.rangeLevel();

    if (lvl > 0) {
      // Upgraded look: banded opalescent shell, moonlight charge spiral inside it
      const fill = this.chargeSteps() / lvl;
      ctx.save();
      ctx.translate(0, -6);
      drawOpalShell(ctx, 10);
      ctx.beginPath(); ctx.arc(0, 0, 9.3, 0, Math.PI * 2); ctx.clip();
      drawChargeSpiral(ctx, 10, t, fill);
      ctx.restore();
      if (fill >= 0.999) {
        ctx.strokeStyle = chargeRGBA(0.4 + 0.3 * Math.sin(t * 6));
        ctx.lineWidth = 1.4;
        ctx.beginPath(); ctx.arc(0, -6, 11.4, 0, Math.PI * 2); ctx.stroke();
      }
    } else {
      // Base look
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
    }

    // Pack tower — always a tower: carried grains stacked and wobbling above the shell
    for (let i = 0; i < this.carrying; i++) {
      const wob = Math.sin(t * 3 + i * 1.9) * (0.8 + i * 0.25);
      grainDot(ctx, wob, -19 - i * 4.6, 2.1, 0.3);
    }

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

    ctx.restore();
  }
}
