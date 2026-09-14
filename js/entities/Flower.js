import { CONFIG } from '../config.js';
import { rand, lerp, dist, clamp } from '../utils.js';
import { state } from '../state.js';
import { getUpgradeLevel, getSeedDropChance } from '../economy.js';
import { Pollen } from './Pollen.js';
import { Debris } from './Debris.js';
import { Seed } from './Seed.js';
import { logEconomy } from '../logging.js';

// ═══════════════════════════════════════════════════════════════
// ENTITY: FLOWER
// ═══════════════════════════════════════════════════════════════
export class Flower {
  constructor(x, y, petals) {
    this.type = 'flower';
    this.x = x;
    this.y = y; // base of stem (on ground)
    this.petals = petals;
    this.maxPetals = petals;

    // Parameterized appearance
    this.stemHeight = rand(...CONFIG.FLOWER_STEM_HEIGHT);
    this.stemCurve = rand(-15, 15);
    this.headRadius = rand(...CONFIG.FLOWER_HEAD_RADIUS);
    this.petalLength = rand(...CONFIG.FLOWER_PETAL_LENGTH);
    this.petalWidth = this.petalLength * rand(0.35, 0.5);
    this.leafCount = Math.floor(rand(1, 3));
    this.leafPositions = [];
    for (let i = 0; i < this.leafCount; i++) {
      this.leafPositions.push({
        t: rand(0.25, 0.7),
        side: Math.random() > 0.5 ? 1 : -1,
        size: rand(6, 10),
      });
    }
    // Color variation
    this.hue = rand(45, 60);
    this.sat = rand(70, 100);
    this.lit = rand(85, 97);
    this.petalColor = `hsl(${this.hue}, ${this.sat}%, ${this.lit}%)`;
    // Center color swaps blue post-first-prestige. Captured at construction
    // so a mid-life prestige doesn't recolor existing flowers (they die in the wipe anyway).
    if (state.prestige > 0) {
      this.centerRGB = CONFIG.FLOWER_CENTER_PRESTIGE_RGB;
      this.centerDyingRGB = CONFIG.FLOWER_CENTER_PRESTIGE_DYING_RGB;
    } else {
      this.centerRGB = CONFIG.FLOWER_CENTER_BASE_RGB;
      this.centerDyingRGB = CONFIG.FLOWER_CENTER_BASE_DYING_RGB;
    }

    // Growth state
    this.state = 'growing';
    this.growthProgress = 0;
    this.growthTime = rand(...CONFIG.GROWTH_TIME) / (1 + getUpgradeLevel('growth_speed') * 0.2);
    this.growthElapsed = 0;
    this.growthHp = 2; // growing plants can take 2 bites before dying

    // Maturity animation
    this.maturityDuration = rand(...CONFIG.MATURITY_ANIM_DURATION);
    this.maturityElapsed = 0;
    this.maturityPetalsRevealed = 0;

    // Stem color
    this.stemColorT = 0; // 0 = light green, 1 = dark green

    // Mature state
    this.petalDropTimer = 0;
    this.petalDropInterval = rand(...CONFIG.PETAL_DROP_INTERVAL);
    this.seedDropTimer = 0;

    // Death animation
    this.deathElapsed = 0;
    this.deathDuration = 800;
    this.deathPhase = 'pulse'; // 'pulse' then 'break'

    this.dead = false;
    this.shakeAmount = 0;
    this.shakeDecay = 0;

    // Health — set live by crowding (spacing.js); slows the whole life cycle
    this.health = 1;
    this.targetHealth = 1;
    this.crowd = 0;
    this.healthPrimed = false;
  }

  // 0 = healthy colours, 1 = fully drab (at the health floor)
  get drab() {
    return clamp((1 - this.health) / (1 - CONFIG.HEALTH_FLOOR), 0, 1);
  }

  get headX() {
    return this.x + this.stemCurve * this.growthDisplay;
  }

  get headY() {
    return this.y - this.stemHeight * this.growthDisplay;
  }

  get growthDisplay() {
    if (this.state === 'growing') return this.growthProgress;
    return 1;
  }

  get stemColor() {
    // Crowded stems drift toward olive
    const d = this.drab * 0.75;
    const r = Math.round(lerp(lerp(144, 34, this.stemColorT), 128, d));
    const g = Math.round(lerp(lerp(238, 139, this.stemColorT), 120, d));
    const b = Math.round(lerp(lerp(144, 34, this.stemColorT), 78, d));
    return `rgb(${r},${g},${b})`;
  }

  get depthScale() {
    const groundFraction = (this.y - CONFIG.GROUND_Y) / CONFIG.GROUND_H;
    return lerp(0.8, 1.0, groundFraction);
  }

  update(dt) {
    // Shake decay
    if (this.shakeAmount > 0) {
      this.shakeDecay += dt;
      this.shakeAmount = Math.max(0, this.shakeAmount - dt * 15);
    }

    // Ease toward crowding health so plants wilt / perk up gradually
    this.health += (this.targetHealth - this.health) * Math.min(1, dt * 1.2);
    const hdt = dt * this.health; // crowding slows growth, maturing and petal drop

    switch (this.state) {
      case 'growing': {
        this.growthElapsed += hdt * 1000;
        this.growthProgress = clamp(this.growthElapsed / this.growthTime, 0, 1);
        if (this.growthProgress >= 1) {
          this.state = 'maturing';
          this.maturityElapsed = 0;
          this.maturityPetalsRevealed = 0;
        }
        break;
      }

      case 'maturing':
        this.maturityElapsed += hdt * 1000;
        const matT = clamp(this.maturityElapsed / this.maturityDuration, 0, 1);
        this.maturityPetalsRevealed = Math.floor(matT * this.petals);
        this.stemColorT = matT;
        if (this.maturityElapsed >= this.maturityDuration) {
          this.state = 'mature';
          this.maturityPetalsRevealed = this.petals;
          this.stemColorT = 1;
          this.petalDropTimer = 0;
        }
        break;

      case 'mature':
        this.stemColorT = 1;
        // Natural petal drop
        this.petalDropTimer += hdt * 1000;
        if (this.petalDropTimer >= this.petalDropInterval) {
          this.petalDropTimer = 0;
          this.petalDropInterval = rand(...CONFIG.PETAL_DROP_INTERVAL);
          this.dropPetal('natural');
        }
        break;

      case 'dying':
        this.deathElapsed += dt * 1000;
        if (this.deathPhase === 'pulse' && this.deathElapsed >= this.deathDuration * 0.5) {
          this.deathPhase = 'break';
          this.spawnDebris();
        }
        if (this.deathElapsed >= this.deathDuration) {
          this.dead = true;
        }
        break;
    }
  }

  // Roll for a seed drop on final petal loss. Post-first-prestige only; chance
  // scales with prestige level. Any cause qualifies (natural or AFID).
  rollSeedDrop(cause) {
    const chance = getSeedDropChance();
    if (chance <= 0) return;
    if (Math.random() >= chance) return;
    const sx = this.x + rand(-30, 30);
    state.entities.seeds.push(new Seed(sx, this.headY));
    logEconomy('seed-drop', 1, cause);
  }

  dropPetal(cause) {
    if (this.petals <= 0) return;
    this.petals--;
    // Spawn pollen from this flower's head
    const angle = (Math.PI * 2 / (this.petals + 1)) * this.petals;
    const px = this.headX + Math.cos(angle) * this.petalLength * 0.5;
    const py = this.headY + Math.sin(angle) * this.petalLength * 0.5;
    state.entities.pollen.push(new Pollen(px, py, cause));

    if (this.petals <= 0) {
      this.rollSeedDrop(cause);
      this.state = 'dying';
      this.deathElapsed = 0;
      this.deathPhase = 'pulse';
    }
  }

  removePetal(cause) {
    // Growing flowers have HP instead of petals
    if (this.state === 'growing') {
      this.growthHp--;
      this.shakeAmount = 6;
      this.shakeDecay = 0;
      logEconomy('destroyed', 1, cause || 'afid-seedling');
      if (this.growthHp <= 0) {
        this.rollSeedDrop(cause || 'afid-seedling');
        this.state = 'dying';
        this.deathElapsed = 0;
        this.deathPhase = 'pulse';
      }
      return;
    }

    if (this.petals <= 0) return;
    this.petals--;
    this.shakeAmount = 4;
    this.shakeDecay = 0;
    logEconomy('destroyed', 1, cause || 'afid');
    if (this.petals <= 0) {
      this.rollSeedDrop(cause || 'afid');
      this.state = 'dying';
      this.deathElapsed = 0;
      this.deathPhase = 'pulse';
    }
  }

  spawnDebris() {
    const scale = this.depthScale;
    // Stem segments
    for (let i = 0; i < 3; i++) {
      const t = i / 3;
      const sx = lerp(this.x, this.headX, t);
      const sy = lerp(this.y, this.headY, t);
      state.entities.debris.push(new Debris(sx, sy, 'stem', scale));
    }
    // Leaves
    for (const leaf of this.leafPositions) {
      const lx = lerp(this.x, this.headX, leaf.t) + leaf.side * 8;
      const ly = lerp(this.y, this.headY, leaf.t);
      state.entities.debris.push(new Debris(lx, ly, 'leaf', scale));
    }
    // Center
    state.entities.debris.push(new Debris(this.headX, this.headY, 'center', scale));
  }

  encourageGrowth() {
    if (this.state !== 'growing') return;
    const boost = CONFIG.CLICK_GROWTH_BOOST + getUpgradeLevel('growth_boost') * 0.08;
    const remaining = this.growthTime - this.growthElapsed;
    this.growthElapsed += remaining * boost;
  }

  hitTestHead(px, py) {
    const scale = this.depthScale;
    const r = (this.headRadius + this.petalLength) * scale;
    return dist(px, py, this.headX, this.headY) <= r;
  }

  hitTestStem(px, py) {
    // Simple bounding box around stem base
    const scale = this.depthScale;
    const w = 12 * scale;
    const h = 20 * scale;
    return px >= this.x - w && px <= this.x + w &&
           py >= this.y - h && py <= this.y;
  }

  render(ctx) {
    if (this.state === 'dying' && this.deathPhase === 'break') return;

    const scale = this.depthScale;
    ctx.save();

    // Shake offset
    let shakeX = 0;
    if (this.shakeAmount > 0) {
      shakeX = Math.sin(this.shakeDecay * 40) * this.shakeAmount;
    }

    const gd = this.growthDisplay;
    const baseX = this.x + shakeX;
    const baseY = this.y;
    const hx = baseX + this.stemCurve * gd;
    const hy = baseY - this.stemHeight * gd;

    // Stem
    ctx.strokeStyle = this.stemColor;
    ctx.lineWidth = 3 * scale;
    ctx.lineCap = 'round';
    ctx.beginPath();
    ctx.moveTo(baseX, baseY);
    ctx.quadraticCurveTo(baseX + this.stemCurve * 0.5 * gd, lerp(baseY, hy, 0.5), hx, hy);
    ctx.stroke();

    // Striations: dark bands across the stem, fading in as the plant approaches maximally unhappy
    const drab = this.drab;
    if (drab > 0.02) {
      ctx.save();
      ctx.strokeStyle = `rgba(92,70,28,${(0.85 * Math.pow(drab, 1.5)).toFixed(3)})`;
      ctx.lineWidth = 3 * scale;
      ctx.lineCap = 'butt';
      ctx.setLineDash([2 * scale, 3 * scale]);
      ctx.beginPath();
      ctx.moveTo(baseX, baseY);
      ctx.quadraticCurveTo(baseX + this.stemCurve * 0.5 * gd, lerp(baseY, hy, 0.5), hx, hy);
      ctx.stroke();
      ctx.restore();
    }

    // Leaves
    if (gd > 0.3) {
      const leafOpacity = clamp((gd - 0.3) / 0.3, 0, 1);
      for (const leaf of this.leafPositions) {
        if (gd < leaf.t) continue;
        const lt = leaf.t * gd;
        const lx = lerp(baseX, hx, lt) + shakeX * 0.5;
        const ly = lerp(baseY, hy, lt);
        ctx.save();
        ctx.globalAlpha = leafOpacity;
        ctx.fillStyle = this.stemColor;
        ctx.translate(lx, ly);
        ctx.rotate(leaf.side * 0.8);
        ctx.scale(scale, scale);
        ctx.beginPath();
        ctx.moveTo(0, 0);
        ctx.quadraticCurveTo(leaf.side * leaf.size, -leaf.size * 0.6, leaf.side * leaf.size * 0.5, -leaf.size);
        ctx.quadraticCurveTo(0, -leaf.size * 0.4, 0, 0);
        ctx.fill();
        ctx.restore();
      }
    }

    // Only draw head if growth is sufficient
    if (gd > 0.7) {
      const headOpacity = clamp((gd - 0.7) / 0.3, 0, 1);
      ctx.globalAlpha = headOpacity;

      // Bud is smaller during growing phase, scales up to full at maturing
      const budScale = this.state === 'growing' ? lerp(0.3, 0.7, clamp((gd - 0.7) / 0.3, 0, 1)) : 1;
      const hr = this.headRadius * scale * budScale;
      const pl = this.petalLength * scale;
      const pw = this.petalWidth * scale;

      // Death pulse effect
      let centerScale = 1;
      let centerColorShift = 0;
      if (this.state === 'dying' && this.deathPhase === 'pulse') {
        const dt = this.deathElapsed / (this.deathDuration * 0.5);
        centerScale = 1 - dt * 0.5;
        centerColorShift = dt;
      }

      // Maturity pulse effect
      let matPulse = 0;
      if (this.state === 'maturing') {
        const pulseT = (this.maturityElapsed % (this.maturityDuration / this.maxPetals)) /
                       (this.maturityDuration / this.maxPetals);
        matPulse = Math.sin(pulseT * Math.PI) * 3 * scale;
      }

      // Petals — crowded plants lose saturation and a little lightness
      const petalFill = drab > 0
        ? `hsl(${this.hue}, ${this.sat * (1 - 0.85 * drab)}%, ${this.lit - 14 * drab}%)`
        : this.petalColor;
      const petalsToDraw = this.state === 'growing' ? 0 : (this.state === 'maturing' ? this.maturityPetalsRevealed + 1 : this.petals);
      // Continuous maturity progress for smooth petal growth
      const matProgress = this.state === 'maturing' ? clamp(this.maturityElapsed / this.maturityDuration, 0, 1) * this.petals : this.petals;
      for (let i = 0; i < Math.min(petalsToDraw, this.maxPetals); i++) {
        // Each petal's individual growth: 0 = just starting, 1 = fully grown
        const petalGrowth = this.state === 'maturing' ? clamp(matProgress - i, 0, 1) : 1;
        if (petalGrowth <= 0) continue;

        const growEase = petalGrowth * (2 - petalGrowth); // ease-out
        const ppl = pl * growEase; // petal length grows
        const ppw = pw * growEase; // petal width grows
        const pDist = (hr + ppl * 0.3 + matPulse) * growEase; // distance from center grows

        const angle = (Math.PI * 2 / this.maxPetals) * i - Math.PI / 2;
        const px = hx + Math.cos(angle) * pDist;
        const py = hy + Math.sin(angle) * pDist;

        ctx.save();
        ctx.translate(px, py);
        ctx.rotate(angle);
        ctx.fillStyle = petalFill;
        ctx.beginPath();
        ctx.ellipse(0, 0, ppl * 0.5, ppw * 0.5, 0, 0, Math.PI * 2);
        ctx.fill();
        ctx.strokeStyle = 'rgba(200,180,100,0.3)';
        ctx.lineWidth = 0.5;
        ctx.stroke();
        ctx.restore();
      }

      // Center
      const cr = hr * centerScale + matPulse * 0.5;
      // Crowded centers dull toward grey-brown
      const dm = drab * 0.7;
      const bR = lerp(this.centerRGB[0], 140, dm);
      const bG = lerp(this.centerRGB[1], 120, dm);
      const bB = lerp(this.centerRGB[2], 90, dm);
      const [dR, dG, dB] = this.centerDyingRGB;
      const cR = Math.round(lerp(bR, dR, centerColorShift));
      const cG = Math.round(lerp(bG, dG, centerColorShift));
      const cB = Math.round(lerp(bB, dB, centerColorShift));
      ctx.fillStyle = `rgb(${cR},${cG},${cB})`;
      ctx.beginPath();
      ctx.arc(hx, hy, Math.max(1, cr), 0, Math.PI * 2);
      ctx.fill();
      ctx.strokeStyle = 'rgba(0,0,0,0.15)';
      ctx.lineWidth = 1;
      ctx.stroke();
    }

    ctx.restore();
  }
}
