# ═══════════════════════════════════════════════════════════════
# ENTITY: AFID (Artificial Flower Inevitable Destroyer) — ported from js/entities/Afid.js
# ═══════════════════════════════════════════════════════════════
class_name Afid
extends RefCounted

var type := "afid"
# HP scales with Petal Count upgrade level (better nutrition = stronger AFIDs)
var max_hp := mini(4, 1 + Economy.level("petal_count"))
var hp := max_hp
# Spawn from left or right edge
var from_right := randf() > 0.5
var x := Config.CANVAS_W + 20.0 if from_right else -20.0
var y := Config.GROUND_Y + Util.rand(10, Config.GROUND_H * 0.7)
var speed := Util.rand_range(Config.AFID_SPEED)
var state := "entering"
var target = null
var bites := 0
var bite_cooldown := 0.0
# Animation
var leg_phase := Util.rand(0, TAU)
var bob_phase := Util.rand(0, TAU)
var dead := false
var squished := false
var squish_time := 0.0
var flash_timer := 0.0

func body_w() -> float:
	return Config.AFID_BODY_W * (1.0 + bites * 0.25)

func update(dt: float) -> void:
	leg_phase += dt * 8.0
	bob_phase += dt * 3.0
	if flash_timer > 0.0:
		flash_timer -= dt

	if squished:
		squish_time += dt
		if squish_time > 0.4:
			dead = true
		return

	match state:
		"entering":
			pick_target()
		"seeking_pollen":
			if target == null or target.dead or target.state != "grounded":
				pick_target()
			else:
				Util.move_toward_entity(self, target.x, target.y, dt)
				if Util.dist(x, y, target.x, target.y) < 8.0:
					state = "eating"
					bite_cooldown = Config.AFID_BITE_TIME
		"seeking_flower":
			if target == null or target.dead or target.state == "dying":
				pick_target()
			else:
				# Move to flower base
				Util.move_toward_entity(self, target.x, target.y, dt)
				if Util.dist(x, y, target.x, target.y) < 12.0:
					state = "eating"
					bite_cooldown = Config.AFID_BITE_TIME
		"eating":
			bite_cooldown -= dt * 1000.0
			if bite_cooldown <= 0.0:
				bite()
		"leaving":
			var exit_x := Config.CANVAS_W + 60.0 if from_right else -60.0
			Util.move_toward_entity(self, exit_x, y, dt)
			if x < -30.0 or x > Config.CANVAS_W + 30.0:
				dead = true

func pick_target() -> void:
	if bites >= Config.AFID_BITES:
		state = "leaving"
		return

	# Check for nearby ground pollen first
	var near_pollen = Util.find_nearest(GameState.entities.pollen, x, y,
		Config.AFID_POLLEN_DETECT_RANGE, func(p): return p.state == "grounded")
	if near_pollen != null:
		target = near_pollen
		state = "seeking_pollen"
		return

	# Target flowers
	var flowers: Array = GameState.entities.flowers.filter(
		func(f): return f.state == "mature" or f.state == "maturing" or f.state == "growing")

	if flowers.is_empty():
		# Check for any ground pollen at all
		var any_pollen = Util.find_nearest(GameState.entities.pollen, x, y,
			INF, func(p): return p.state == "grounded")
		if any_pollen != null:
			target = any_pollen
			state = "seeking_pollen"
		else:
			state = "leaving"
		return

	# Pick from 3 closest flowers (stable sort, like the JS)
	var keyed: Array = []
	for i in flowers.size():
		keyed.push_back([Util.dist(x, y, flowers[i].x, flowers[i].y), i, flowers[i]])
	keyed.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var candidates: Array = []
	for i in mini(Config.AFID_TARGET_COUNT, keyed.size()):
		candidates.push_back(keyed[i][2])
	target = Util.rand_from(candidates)
	state = "seeking_flower"

func bite() -> void:
	bites += 1
	bite_cooldown = Config.AFID_BITE_TIME

	if state == "eating" and target != null:
		GameLog.event("afid_bite", { "on": target.type, "x": int(round(target.x)), "y": int(round(target.y)), "bite": bites })
		if target.type == "pollen" and target.state == "grounded":
			target.dead = true
			GameLog.economy("eaten", 1, "afid-pollen")
		elif target.type == "flower":
			target.remove_petal("afid")
			target.shake_amount = 5.0

	if bites >= Config.AFID_BITES:
		state = "leaving"
	elif target != null and not target.dead and target.state != "dying":
		# Stay on current target if it's still alive
		state = "eating"
		bite_cooldown = Config.AFID_BITE_TIME
	else:
		# Target gone — find a new one
		pick_target()

func take_damage(amount: int, by: String = "click") -> void:
	hp -= amount
	flash_timer = 0.12
	if hp <= 0:
		squished = true
		squish_time = 0.0
		GameState.afid_kills += 1
		GameLog.event("afid_kill", { "by": by, "x": int(round(x)), "y": int(round(y)), "bites": bites })

func hit_test(px: float, py: float) -> bool:
	return Util.point_in_circle(px, py, x, y, body_w() + 5.0)

func render(pen: Pen) -> void:
	pen.save()
	pen.translate(x, y + sin(bob_phase) * 1.5)

	if squished:
		# Spark-and-collapse death animation
		var t := squish_time / 0.4
		pen.scale(1.0, maxf(0.1, 1.0 - t * 0.9))
		pen.alpha = 1.0 - t
		# Sparks
		if t < 0.7:
			for s in 4:
				var angle := (s / 4.0) * TAU + t * 5.0
				var spark_dist := 8.0 + t * 20.0
				pen.fill_circle(cos(angle) * spark_dist, sin(angle) * spark_dist, 1.5 - t, Color("#ffcc00"))

	var bw := body_w()
	var bh := Config.AFID_BODY_H
	var dark := Color("#6b2a12")
	var seam := Color("#8b3a1a")

	# Angular jointed legs
	for i in range(-1, 2):
		var leg_x := i * bw * 0.5
		var leg_move := sin(leg_phase + i * 1.2) * 2.0
		var knee_x := leg_x + leg_move * 0.5
		var knee_y := bh * 0.5
		pen.polyline(PackedVector2Array([Vector2(leg_x, 0), Vector2(knee_x + leg_move * 0.3, knee_y),
			Vector2(leg_x + leg_move, bh + 3.0)]), dark, 1.5)

	# Body — burnt orange mechanical shell
	pen.fill_ellipse(0, 0, bw, bh, Color("#c45c2c"))
	pen.stroke_ellipse(0, 0, bw, bh, seam, 1.2)

	# Plate seam lines — divide body into quadrants (both lie inside the shell)
	pen.line(0, -bh, 0, bh, seam, 0.8)
	pen.line(-bw, 0, bw, 0, seam, 0.8)
	# Bolts where plates meet the edge
	for b in [[0.0, -bh * 0.7], [0.0, bh * 0.7], [-bw * 0.7, 0.0], [bw * 0.7, 0.0]]:
		pen.fill_circle(b[0], b[1], 1.2, Color("#5a2010"))

	# Stiff antennae with sensor bulbs
	var ant := sin(leg_phase * 0.7) * 1.0 # stiffer movement
	pen.line(-bw * 0.3, -bh, -bw * 0.5 + ant, -bh - 9.0, dark, 1.5)
	pen.line(bw * 0.3, -bh, bw * 0.5 - ant, -bh - 9.0, dark, 1.5)
	# Sensor bulbs (larger than organic tips)
	pen.fill_circle(-bw * 0.5 + ant, -bh - 9.0, 2.2, Color("#d44a20"))
	pen.fill_circle(bw * 0.5 - ant, -bh - 9.0, 2.2, Color("#d44a20"))
	# Sensor glow
	pen.fill_circle(-bw * 0.5 + ant, -bh - 9.0, 3.0, Util.rgb(255, 120, 40, 0.4))
	pen.fill_circle(bw * 0.5 - ant, -bh - 9.0, 3.0, Util.rgb(255, 120, 40, 0.4))

	# Flash on hit — orange-white for mechanical
	if flash_timer > 0.0:
		pen.fill_ellipse(0, 0, bw, bh, Util.rgb(255, 180, 80, clampf(flash_timer / 0.12, 0.0, 0.6)))

	# HP indicator (if multi-hit)
	if max_hp > 1 and not squished:
		pen.text(str(hp), 0, -bh - 14.0, 8, Color(1, 1, 1, 0.8), "center")

	pen.restore()
