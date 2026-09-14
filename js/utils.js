// ═══════════════════════════════════════════════════════════════
// UTILITIES
// ═══════════════════════════════════════════════════════════════
export function rand(min, max) { return Math.random() * (max - min) + min; }
export function randInt(min, max) { return Math.floor(rand(min, max + 1)); }
export function randFrom(arr) { return arr[Math.floor(Math.random() * arr.length)]; }
export function lerp(a, b, t) { return a + (b - a) * Math.max(0, Math.min(1, t)); }
export function dist(x1, y1, x2, y2) { return Math.hypot(x2 - x1, y2 - y1); }
export function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)); }
export function pointInCircle(px, py, cx, cy, r) { return dist(px, py, cx, cy) <= r; }
export function pointInEllipse(px, py, cx, cy, rx, ry, angle) {
  const cos = Math.cos(-angle), sin = Math.sin(-angle);
  const dx = px - cx, dy = py - cy;
  const tx = cos * dx - sin * dy;
  const ty = sin * dx + cos * dy;
  return (tx * tx) / (rx * rx) + (ty * ty) / (ry * ry) <= 1;
}

export function moveToward(entity, tx, ty, dt, yDamping = 1) {
  const d = dist(entity.x, entity.y, tx, ty);
  if (d < 1) return;
  entity.x += (tx - entity.x) / d * entity.speed * dt;
  entity.y += (ty - entity.y) / d * entity.speed * dt * yDamping;
}

export function findNearest(entities, x, y, range, filterFn) {
  const candidates = entities.filter(
    e => filterFn(e) && dist(x, y, e.x, e.y) < range
  );
  if (candidates.length === 0) return null;
  candidates.sort((a, b) => dist(x, y, a.x, a.y) - dist(x, y, b.x, b.y));
  return candidates[0];
}
