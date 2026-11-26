import { CONFIG } from './config.js';
import { state } from './state.js';
import { getUpgradeLevel, spendPollen, UPGRADES, getUpgradeCost, setOpenShopCallback, getPrestigeCost, isPrestigeVisible, doPrestige } from './economy.js';
import { saveGame } from './save.js';

// ═══════════════════════════════════════════════════════════════
// SHOP UI
// ═══════════════════════════════════════════════════════════════

// Shop auto-hide/tab logic
let shopHideTimer = null;
const SHOP_HIDE_DELAY = 1000; // ms before auto-hide

export function openShop() {
  const sidebar = document.getElementById('shop-sidebar');
  const tab = document.getElementById('shop-tab');
  sidebar.classList.add('open');
  tab.classList.remove('visible');
  renderUpgradeList();
  resetShopHideTimer();
}

function hideShop() {
  const sidebar = document.getElementById('shop-sidebar');
  const tab = document.getElementById('shop-tab');
  sidebar.classList.remove('open');
  if (state.shopRevealed) tab.classList.add('visible');
}

function resetShopHideTimer() {
  if (shopHideTimer) clearTimeout(shopHideTimer);
  shopHideTimer = setTimeout(hideShop, SHOP_HIDE_DELAY);
}

// Register the callback so economy.js can call openShop without circular import
setOpenShopCallback(openShop);

export function initShopListeners() {
  // Tab hover opens shop; sidebar interaction resets timer
  document.getElementById('shop-tab').addEventListener('mouseenter', () => {
    if (state.shopRevealed) openShop();
  });
  document.getElementById('shop-sidebar').addEventListener('mouseenter', () => {
    // Catching it mid-hide slides it back out from wherever it is
    const sidebar = document.getElementById('shop-sidebar');
    if (state.shopRevealed && !sidebar.classList.contains('open')) openShop();
    if (shopHideTimer) clearTimeout(shopHideTimer);
  });
  document.getElementById('shop-sidebar').addEventListener('mouseleave', () => {
    resetShopHideTimer();
  });
}

// ═══════════════════════════════════════════════════════════════
// UPGRADE LIST RENDERING
// ═══════════════════════════════════════════════════════════════
export function renderUpgradeList() {
  const list = document.getElementById('upgrade-list');
  list.innerHTML = '';

  for (const upg of UPGRADES) {
    // Hide if it requires another upgrade that hasn't been bought
    if (upg.requires && !getUpgradeLevel(upg.requires)) continue;

    const lvl = getUpgradeLevel(upg.id);

    // Hide if already at max level
    if (upg.maxLevel && lvl >= upg.maxLevel) continue;

    const cost = getUpgradeCost(upg);
    const canAfford = state.pollenBank >= cost;

    const btn = document.createElement('button');
    btn.className = 'upgrade-btn' + (canAfford ? '' : ' disabled');
    btn.innerHTML = `
      <span class="upgrade-name">${upg.name}${upg.maxLevel === 1 ? '' : ` (Lv.${lvl}${upg.maxLevel ? '/' + upg.maxLevel : ''})`}</span>
      <span class="upgrade-desc">${upg.desc} — ${upg.effect(lvl + 1)}</span>
      ${upg.flavor ? `<span class="upgrade-flavor">${upg.flavor}</span>` : ''}
      <span class="upgrade-cost">Cost: ${cost} pollen</span>
    `;
    btn.onclick = () => {
      if (upg.maxLevel && lvl >= upg.maxLevel) return;
      if (spendPollen(cost, upg.id)) {
        state.upgrades[upg.id] = (state.upgrades[upg.id] || 0) + 1;
        if (upg.onBuy) upg.onBuy();
        renderUpgradeList();
        saveGame();
      }
    };
    list.appendChild(btn);
  }

  // Prestige button — rendered separately from the standard upgrades because
  // its cost comes from state.prestige (not an upgrade level) and its onBuy
  // wipes state.upgrades entirely.
  if (isPrestigeVisible()) {
    const cost = getPrestigeCost();
    const canAfford = state.pollenBank >= cost;
    const nextTier = state.prestige + 1;
    const btn = document.createElement('button');
    btn.className = 'upgrade-btn prestige-btn' + (canAfford ? '' : ' disabled');
    btn.innerHTML = `
      <span class="upgrade-name">Prestige (→ Tier ${nextTier})</span>
      <span class="upgrade-desc">Reset the garden. ${nextTier === 1 ? 'Flowers begin to seed themselves on death.' : 'Seed drop chance grows.'}</span>
      <span class="upgrade-cost">Cost: ${cost} pollen</span>
    `;
    btn.onclick = () => {
      if (state.pollenBank < cost) return;
      if (!spendPollen(cost, 'prestige')) return;
      doPrestige();
      renderUpgradeList();
      saveGame();
    };
    list.appendChild(btn);
  }
}

// ═══════════════════════════════════════════════════════════════
// AMBASSADOR SPEECH
// ═══════════════════════════════════════════════════════════════
let lastSpeechKey = '';

export function updateAmbassadorSpeech() {
  const el = document.getElementById('ambassador-speech');
  if (!el) return;

  let text = '';
  let key = '';

  const plotLevel = (state.upgrades.garden_plots || 0) + CONFIG.STARTING_PLOTS;
  const hasAfids = plotLevel >= 5;
  const kills = state.afidKills || 0;
  const hasBeetle = getUpgradeLevel('beetle') > 0;

  if (hasBeetle) {
    key = 'beetle';
    text = 'The garden grows strong!';
  } else if (kills > 0) {
    key = 'kills';
    text = 'Spotted you squishing bugs!';
  } else if (hasAfids) {
    key = 'afids';
    text = 'Watch out — something approaches...';
  } else if (plotLevel >= 3) {
    key = 'growing';
    text = 'Your garden is coming along nicely!';
  } else {
    key = 'welcome';
    text = 'Welcome to the garden!';
  }

  if (key !== lastSpeechKey) {
    lastSpeechKey = key;
    el.textContent = text;
  }
}

// ═══════════════════════════════════════════════════════════════
// AMBASSADOR DRAWING
// ═══════════════════════════════════════════════════════════════
export function drawAmbassador() {
  const canvas = document.getElementById('ambassador-canvas');
  if (!canvas) return;
  const ctx = canvas.getContext('2d');
  canvas.width = 160;
  canvas.height = 110;
  ctx.clearRect(0, 0, 160, 110);

  const cx = 80, cy = 55;
  const time = state.time;

  ctx.save();
  // Gentle bob
  ctx.translate(0, Math.sin(time * 1.5) * 2);

  // Legs (under body)
  ctx.strokeStyle = '#1a1a1a';
  ctx.lineWidth = 2;
  for (let side = -1; side <= 1; side += 2) {
    for (let i = 0; i < 3; i++) {
      const legX = cx + side * (8 + i * 8);
      const legY = cy + 18;
      const wobble = Math.sin(time * 3 + i + side) * 3;
      ctx.beginPath();
      ctx.moveTo(legX, cy + 10);
      ctx.lineTo(legX + side * 5 + wobble, legY + wobble);
      ctx.stroke();
    }
  }

  // Body (oval)
  ctx.fillStyle = '#e53935';
  ctx.beginPath();
  ctx.ellipse(cx, cy, 28, 18, 0, 0, Math.PI * 2);
  ctx.fill();
  ctx.strokeStyle = '#b71c1c';
  ctx.lineWidth = 1.5;
  ctx.stroke();

  // Center line
  ctx.strokeStyle = '#1a1a1a';
  ctx.lineWidth = 2;
  ctx.beginPath();
  ctx.moveTo(cx, cy - 18);
  ctx.lineTo(cx, cy + 18);
  ctx.stroke();

  // Spots
  ctx.fillStyle = '#1a1a1a';
  const spots = [[-12, -5, 4], [10, -3, 3.5], [-8, 7, 3], [13, 8, 3.5], [-15, 2, 2.5], [7, -10, 2.5]];
  for (const [sx, sy, sr] of spots) {
    ctx.beginPath();
    ctx.arc(cx + sx, cy + sy, sr, 0, Math.PI * 2);
    ctx.fill();
  }

  // Head
  ctx.fillStyle = '#1a1a1a';
  ctx.beginPath();
  ctx.arc(cx, cy - 20, 10, 0, Math.PI * 2);
  ctx.fill();

  // Eyes
  ctx.fillStyle = '#fff';
  ctx.beginPath();
  ctx.arc(cx - 4, cy - 22, 3, 0, Math.PI * 2);
  ctx.arc(cx + 4, cy - 22, 3, 0, Math.PI * 2);
  ctx.fill();
  ctx.fillStyle = '#1a1a1a';
  ctx.beginPath();
  ctx.arc(cx - 3.5, cy - 22, 1.5, 0, Math.PI * 2);
  ctx.arc(cx + 4.5, cy - 22, 1.5, 0, Math.PI * 2);
  ctx.fill();

  // Antennae
  ctx.strokeStyle = '#1a1a1a';
  ctx.lineWidth = 1.5;
  const antWob = Math.sin(time * 2) * 4;
  ctx.beginPath();
  ctx.moveTo(cx - 5, cy - 28);
  ctx.quadraticCurveTo(cx - 12 + antWob, cy - 42, cx - 8 + antWob, cy - 46);
  ctx.moveTo(cx + 5, cy - 28);
  ctx.quadraticCurveTo(cx + 12 - antWob, cy - 42, cx + 8 - antWob, cy - 46);
  ctx.stroke();

  // Antenna tips
  ctx.fillStyle = '#1a1a1a';
  ctx.beginPath();
  ctx.arc(cx - 8 + antWob, cy - 46, 2.5, 0, Math.PI * 2);
  ctx.arc(cx + 8 - antWob, cy - 46, 2.5, 0, Math.PI * 2);
  ctx.fill();

  // Arms (waving)
  ctx.strokeStyle = '#1a1a1a';
  ctx.lineWidth = 2.5;
  const armWave = Math.sin(time * 2.5) * 0.3;
  ctx.beginPath();
  ctx.moveTo(cx - 28, cy - 2);
  ctx.quadraticCurveTo(cx - 40, cy - 15 + Math.sin(time * 3) * 5, cx - 35, cy - 25);
  ctx.stroke();
  ctx.beginPath();
  ctx.moveTo(cx + 28, cy - 2);
  ctx.quadraticCurveTo(cx + 40, cy - 10 + armWave * 10, cx + 38, cy + 5);
  ctx.stroke();

  ctx.restore();
}
