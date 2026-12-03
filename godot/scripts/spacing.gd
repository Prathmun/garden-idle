# ═══════════════════════════════════════════════════════════════
# PLANT SPACING — nudge on landing + live crowding health.
# Ported from js/spacing.js.
# ═══════════════════════════════════════════════════════════════
class_name Spacing

const FIELD_L := 10.0
const FIELD_R := Config.CANVAS_W - 10.0

# Depth (the random y) counts less than left-right, so the player isn't
# punished much for a decision they didn't make.
static func plant_dist(ax: float, ay: float, bx: float, by: float) -> float:
	var dy := (ay - by) * Config.CROWD_DEPTH_WEIGHT
	return sqrt((ax - bx) * (ax - bx) + dy * dy)

# Slide a landing seed to the nearest clear x, searching outward on both sides.
# Plants can still sit pretty close, just not pixel close. Soft rule: if nothing
# is clear within NUDGE_SEARCH, the seed lands where it fell.
static func resolve_nudge(x: float, y: float) -> float:
	var r := Config.NUDGE_RADIUS
	if r <= 0.0:
		return x
	var others: Array = []
	for f in GameState.entities.flowers:
		if f.state != "dying":
			others.push_back(Vector2(f.x, f.y))
	for s in GameState.entities.seeds:
		if s.state == "skid":
			others.push_back(Vector2(s.to_x, s.y))
	var clear := func(cx: float) -> bool:
		for o in others:
			if plant_dist(cx, y, o.x, o.y) < r:
				return false
		return true
	if clear.call(x):
		return x
	# Prefer sliding away from the nearest neighbour, like bouncing off its leaves
	var near: Vector2 = others[0]
	var nd := INF
	for o in others:
		var d := plant_dist(x, y, o.x, o.y)
		if d < nd:
			nd = d
			near = o
	var side := 0.0
	if absf(x - near.x) < 0.01:
		side = -1.0 if randf() < 0.5 else 1.0
	else:
		side = signf(x - near.x)
	for off in range(1, Config.NUDGE_SEARCH + 1):
		for s in [side, -side]:
			var cx: float = x + s * off
			if cx >= FIELD_L and cx <= FIELD_R and clear.call(cx):
				return cx
	return x

static func crowd_strength() -> float:
	return Config.CROWD_STRENGTH * maxf(0.0, 1.0 - Economy.level("spacing") * Config.SPACING_UPGRADE_PER_LEVEL)

# Live, every frame: each plant's target health from its neighbours
# (closer ones count more). A plant perks up when a neighbour dies.
static func update_crowding() -> void:
	var r := Config.CROWD_RADIUS
	var s := crowd_strength()
	var alive: Array = GameState.entities.flowers.filter(func(f): return f.state != "dying")
	for f in alive:
		var c := 0.0
		for g in alive:
			if g == f:
				continue
			var d := plant_dist(f.x, f.y, g.x, g.y)
			if d < r:
				c += 1.0 - d / r
		f.crowd = c
		f.target_health = clampf(1.0 - s * c, Config.HEALTH_FLOOR, 1.0)
		# New plants start at their crowded health rather than fading down to it
		if not f.health_primed:
			f.health = f.target_health
			f.health_primed = true
