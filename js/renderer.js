import { CONFIG } from './config.js';
import { state, dirtRocks } from './state.js';
import { lerp, clamp } from './utils.js';
import { getUpgradeLevel, formatPollen } from './economy.js';
import { SNAIL_BAND, SNAIL_BOX_CX } from './entities/Snail.js';
import { renderEffects } from './effects.js';

// ═══════════════════════════════════════════════════════════════
// HOMESICKNESS BAND MARKERS — placeholder tell so you can see where the
// charge bumps are. One flag per unlocked band line; brightens once the
// snail has crossed it this trip.
// ═══════════════════════════════════════════════════════════════
function renderBandMarkers(ctx) {
  const lvl = getUpgradeLevel('snail_range');
  const snail = state.entities.snails[0];
  if (!snail || lvl <= 0) return;
  const crossed = snail.chargeSteps();
  const gy = CONFIG.GROUND_Y;
  ctx.save();
  for (let k = 1; k <= lvl; k++) {
    const fx = SNAIL_BOX_CX + k * SNAIL_BAND;
    ctx.strokeStyle = 'rgba(90,60,30,0.45)';
    ctx.lineWidth = 1.5;
    ctx.beginPath(); ctx.moveTo(fx, gy + 6); ctx.lineTo(fx, gy - 16); ctx.stroke();
    ctx.fillStyle = k <= crossed ? 'rgba(232,123,160,0.85)' : 'rgba(232,123,160,0.35)';
    ctx.beginPath(); ctx.moveTo(fx, gy - 16); ctx.lineTo(fx + 10, gy - 12.5); ctx.lineTo(fx, gy - 9); ctx.fill();
  }
  ctx.restore();
}

// ═══════════════════════════════════════════════════════════════
// POLLEN BOX
// ═══════════════════════════════════════════════════════════════
function renderPollenBox(ctx) {
  const bx = CONFIG.BOX_X;
  const by = CONFIG.BOX_Y;
  const bw = CONFIG.BOX_W;
  const bh = CONFIG.BOX_H;

  ctx.save();

  // Wiggle animation
  if (state.pollenBoxWiggle > 0) {
    const wobble = Math.sin(state.pollenBoxWiggle * 30) * state.pollenBoxWiggle * 5;
    ctx.translate(wobble, 0);
  }

  // Box body
  ctx.fillStyle = '#8B6914';
  ctx.strokeStyle = '#6B4F10';
  ctx.lineWidth = 2;
  ctx.fillRect(bx, by, bw, bh);
  ctx.strokeRect(bx, by, bw, bh);

  // Box front shading
  ctx.fillStyle = 'rgba(0,0,0,0.1)';
  ctx.fillRect(bx, by + bh * 0.6, bw, bh * 0.4);

  // Lid
  const lidOpen = state.pollenBoxWiggle > 0.1 ? 3 : 0;
  ctx.fillStyle = '#A07830';
  ctx.strokeStyle = '#6B4F10';
  ctx.lineWidth = 2;
  ctx.beginPath();
  ctx.moveTo(bx - 3, by - lidOpen);
  ctx.lineTo(bx + bw + 3, by - lidOpen);
  ctx.lineTo(bx + bw - 2, by - 10 - lidOpen);
  ctx.lineTo(bx + 2, by - 10 - lidOpen);
  ctx.closePath();
  ctx.fill();
  ctx.stroke();

  // Pollen count on box
  ctx.fillStyle = '#FFE082';
  ctx.font = 'bold 12px monospace';
  ctx.textAlign = 'center';
  ctx.fillText(formatPollen(state.pollenBank), bx + bw / 2, by + bh / 2 + 4);

  ctx.restore();
}

// ═══════════════════════════════════════════════════════════════
// RENDERING PIPELINE
// ═══════════════════════════════════════════════════════════════
export function render(ctx) {
  ctx.clearRect(0, 0, CONFIG.CANVAS_W, CONFIG.CANVAS_H);

  // Sky gradient
  const skyGrad = ctx.createLinearGradient(0, 0, 0, CONFIG.GROUND_Y);
  skyGrad.addColorStop(0, CONFIG.SKY_TOP);
  skyGrad.addColorStop(1, CONFIG.SKY_BOTTOM);
  ctx.fillStyle = skyGrad;
  ctx.fillRect(0, 0, CONFIG.CANVAS_W, CONFIG.GROUND_Y);

  // Ambient clouds
  for (const cloud of state.ambientClouds) {
    cloud.render(ctx);
  }

  // Ground gradient
  const gndGrad = ctx.createLinearGradient(0, CONFIG.GROUND_Y, 0, CONFIG.CANVAS_H);
  gndGrad.addColorStop(0, CONFIG.GROUND_TOP);
  gndGrad.addColorStop(1, CONFIG.GROUND_BOTTOM);
  ctx.fillStyle = gndGrad;
  ctx.fillRect(0, CONFIG.GROUND_Y, CONFIG.CANVAS_W, CONFIG.GROUND_H);

  // Dirt texture rocks
  for (const rock of dirtRocks) {
    ctx.fillStyle = rock.color;
    ctx.beginPath();
    ctx.moveTo(rock.x + rock.verts[0].dx, rock.y + rock.verts[0].dy);
    for (let v = 1; v < rock.verts.length; v++) {
      ctx.lineTo(rock.x + rock.verts[v].dx, rock.y + rock.verts[v].dy);
    }
    ctx.closePath();
    ctx.fill();
  }

  // Ground line highlight
  ctx.strokeStyle = 'rgba(255,255,255,0.15)';
  ctx.lineWidth = 1;
  ctx.beginPath();
  ctx.moveTo(0, CONFIG.GROUND_Y);
  ctx.lineTo(CONFIG.CANVAS_W, CONFIG.GROUND_Y);
  ctx.stroke();

  // Snail band markers (behind everything on the ground)
  renderBandMarkers(ctx);

  // Collect all ground entities and sort by y-position (depth sort)
  const allEntities = [
    ...state.entities.flowers,
    ...state.entities.seeds,
    ...state.entities.pollen,
    ...state.entities.afids,
    ...state.entities.snails,
    ...state.entities.debris,
    ...state.entities.beetles,
    ...state.entities.grass,
  ];

  allEntities.sort((a, b) => a.y - b.y);

  for (const entity of allEntities) {
    entity.render(ctx);
  }

  // Pollen box — top layer so the count stays readable when you plant over it
  renderPollenBox(ctx);

  // Snail turn-in effects play over the box
  renderEffects(ctx);

  // HUD (pollen count shown on box only)

  // AFID spawn timer bar — visible when AFIDs are active
  if (state.afidSpawnInterval > 0) {
    const barW = CONFIG.CANVAS_W - 40;
    const barH = 10;
    const barX = 20;
    const barY = 50;

    // Background
    ctx.fillStyle = 'rgba(0,0,0,0.3)';
    ctx.fillRect(barX, barY, barW, barH);

    // Fill — cool to warm as next AFID approaches
    const fill = clamp(state.afidSpawnTimer / state.afidSpawnInterval, 0, 1);
    const r = Math.round(lerp(80, 220, fill));
    const g = Math.round(lerp(140, 50, fill));
    ctx.fillStyle = `rgb(${r},${g},50)`;
    ctx.fillRect(barX, barY, barW * fill, barH);

    // Outer border
    ctx.strokeStyle = 'rgba(255,255,255,0.25)';
    ctx.lineWidth = 1;
    ctx.strokeRect(barX, barY, barW, barH);

    // Label
    ctx.fillStyle = 'rgba(255,255,255,0.65)';
    ctx.font = '10px monospace';
    ctx.textAlign = 'left';
    const secLeft = ((state.afidSpawnInterval - state.afidSpawnTimer) / 1000).toFixed(1);
    const perSec = (state.afidSpawnInterval / 1000).toFixed(0);
    ctx.fillText(`AFID every ${perSec}s  |  next: ${secLeft}s`, barX, barY - 4);

    // Small AFID icon at fill position
    const markerX = barX + barW * fill;
    ctx.fillStyle = '#c45c2c';
    ctx.beginPath();
    ctx.ellipse(markerX, barY + barH + 7, 5, 3.5, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = '#8b3a1a';
    ctx.lineWidth = 0.8;
    ctx.stroke();
    // antennae
    ctx.strokeStyle = '#6b2a12';
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.moveTo(markerX - 2, barY + barH + 3);
    ctx.lineTo(markerX - 4, barY + barH + 0);
    ctx.moveTo(markerX + 2, barY + barH + 3);
    ctx.lineTo(markerX + 4, barY + barH + 0);
    ctx.stroke();
  }

  // Debug panel
  if (CONFIG.DEBUG_MODE) {
    const dp = document.getElementById('debug-panel');
    dp.classList.add('visible');
    const interval = state.afidSpawnInterval > 0 ? (state.afidSpawnInterval / 1000).toFixed(1) + 's' : 'off';
    const snail = state.entities.snails[0];
    const living = state.entities.flowers.filter(f => f.state !== 'dying');
    const avgHealth = living.length ? Math.round(living.reduce((a, f) => a + f.health, 0) / living.length * 100) + '%' : '—';
    dp.textContent = [
      snail ? `Snail: ${snail.carrying}/${snail.capacity} · charge ${snail.chargeSteps()}/${getUpgradeLevel('snail_range')} ×${snail.multiplier().toFixed(1)}` : 'Snail: —',
      `Garden health: ${avgHealth}`,
      `Flowers: ${state.entities.flowers.length}`,
      `Pollen (ground): ${state.entities.pollen.filter(p => p.state === 'grounded').length}`,
      `AFIDs: ${state.entities.afids.length}`,
      `Cycle: ${interval}`,
      `Seeds: ${state.entities.seeds.length}`,
      `Beetles: ${state.entities.beetles.length}`,
      `AFID Kills: ${state.afidKills || 0}`,
      `FPS: ${Math.round(1 / (performance.now() - state._lastFrame || 16) * 1000)}`,
    ].join(' | ');
  }
}
