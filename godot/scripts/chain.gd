# ═══════════════════════════════════════════════════════════════
# CHAIN LIGHTNING (v1.2) — when charged, a click on pollen arcs to nearby
# pollen. From each grain it hops to the nearest clickable grain within
# CHAIN_HOP_RANGE that it hasn't hit yet, up to Economy.chain_targets() hops,
# with CHAIN_HOP_DELAY between hops so you can watch it travel. Every grain it
# hits is collected as if clicked. It only spends its charge when there's at
# least one grain to hop to. The charge itself lives in GameState.
# ═══════════════════════════════════════════════════════════════
class_name Chain

static var active: Array = [] # chains still hopping: { targets, idx, t, from }

static func reset() -> void:
	active = []

static func box_target() -> Dictionary:
	return { "type": "box", "x": Config.BOX_X + Config.BOX_W / 2.0, "y": Config.BOX_Y }

# The grains a chain from `first` would hop to, in order
static func pick_targets(first, count: int) -> Array:
	var picked: Array = [first]
	var out: Array = []
	var cur = first
	while out.size() < count:
		var best = null
		var best_d := Config.CHAIN_HOP_RANGE
		for p in GameState.entities.pollen:
			if picked.has(p) or not ClickRules.is_clickable_pollen(p):
				continue
			var d := Util.dist(cur.x, cur.y, p.x, p.y)
			if d <= best_d:
				best = p
				best_d = d
		if best == null:
			break
		picked.push_back(best)
		out.push_back(best)
		cur = best
	return out

# Fires from the grain just clicked. Returns true if it chained (and spent the charge).
static func fire(first) -> bool:
	if not GameState.chain_ready():
		return false
	var targets := pick_targets(first, Economy.chain_targets())
	if targets.is_empty():
		return false
	GameState.chain_charge = 0.0
	active.push_back({ "targets": targets, "idx": 0, "t": 0.0, "from": Vector2(first.x, first.y) })
	Effects.spawn_pop(first.x, first.y)
	GameLog.event("chain", { "x": int(round(first.x)), "y": int(round(first.y)), "targets": targets.size() })
	return true

static func update(dt: float) -> void:
	GameState.chain_charge = minf(GameState.chain_charge + dt, 999.0)
	for c in active:
		c.t += dt
		while c.idx < c.targets.size() and c.t >= Config.CHAIN_HOP_DELAY * (c.idx + 1):
			var p = c.targets[c.idx]
			c.idx += 1
			# Taken some other way since the chain picked it? Skip it, keep hopping from here.
			if p.dead or not ClickRules.is_clickable_pollen(p):
				continue
			var to := Vector2(p.x, p.y)
			Effects.spawn_bolt(c.from, to)
			Effects.spawn_pop(to.x, to.y)
			p.collect(box_target())
			c.from = to
	active = active.filter(func(c): return c.idx < c.targets.size())
