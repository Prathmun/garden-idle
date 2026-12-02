# ═══════════════════════════════════════════════════════════════
# ENTITY: DUNG BEETLE — ported from js/entities/DungBeetle.js
# ═══════════════════════════════════════════════════════════════
class_name DungBeetle
extends RefCounted

var type := "beetle"
var x: float
var y := Config.GROUND_Y + Util.rand(15, Config.GROUND_H * 0.5)
var direction := 1.0
var state := "arriving"
var target = null
var hit_cooldown := 0.0
var leg_phase := Util.rand(0, TAU)
var bob_phase := Util.rand(0, TAU)
var dead := false
# Ball position (cosmetic, follows beetle)
var ball := Vector2.ZERO
var arrival_target_x := Config.CANVAS_W * Util.rand(0.3, 0.7)
var speed := 0.0 # kept current from the upgrade each frame (move_toward reads it)

func _init(start_x: float) -> void:
	x = start_x
	direction = -1.0 if start_x > Config.CANVAS_W / 2.0 else 1.0
	ball = Vector2(x - direction * 12.0, y)
	speed = current_speed()

func current_speed() -> float:
	return Config.BEETLE_SPEED + Economy.level("beetle_speed") * 8.0

func damage() -> int:
	return Config.BEETLE_BALL_DAMAGE + Economy.level("beetle_damage")

func ball_radius() -> float:
	return clampf(Config.BEETLE_BALL_RADIUS + Economy.level("beetle_damage"), 5.0, 12.0)

func update(dt: float) -> void:
	speed = current_speed()
	leg_phase += dt * 6.0
	bob_phase += dt * 2.5
	if hit_cooldown > 0.0:
		hit_cooldown -= dt

	match state:
		"arriving":
			Util.move_toward_entity(self, arrival_target_x, y, dt, 0.3)
			ball = Vector2(x + direction * 12.0, y)
			if absf(x - arrival_target_x) < 5.0:
				state = "patrolling"
		"patrolling":
			# Wander
			x += direction * speed * dt
			if x > Config.CANVAS_W - 40.0:
				direction = -1.0
			if x < 40.0:
				direction = 1.0
			ball = Vector2(x + direction * (12.0 + ball_radius()), y)
			# Scan for AFIDs (only after hit cooldown expires)
			if hit_cooldown <= 0.0:
				find_afid()
		"hunting":
			if target == null or target.dead or target.squished:
				state = "patrolling"
				target = null
			else:
				direction = 1.0 if target.x > x else -1.0
				Util.move_toward_entity(self, target.x, target.y, dt, 0.3)
				ball = Vector2(x + direction * (12.0 + ball_radius()), y)
				# Ball-AFID collision
				if Util.dist(ball.x, ball.y, target.x, target.y) < ball_radius() + Config.AFID_BODY_W:
					target.take_damage(damage(), "beetle")
					hit_cooldown = Config.BEETLE_HIT_COOLDOWN
					target = null
					state = "patrolling"

func find_afid() -> void:
	var t = Util.find_nearest(GameState.entities.afids, x, y, Config.BEETLE_DETECT_RANGE,
		func(a): return not a.squished and not a.dead)
	if t == null:
		return
	target = t
	state = "hunting"

func render(pen: Pen) -> void:
	pen.save()
	var bob := sin(bob_phase) * 1.0

	# Ball
	var br := ball_radius()
	pen.save()
	pen.translate(ball.x, ball.y + bob * 0.5)
	pen.fill_ellipse(0, br * 0.6, br * 1.1, br * 0.3, Color(0, 0, 0, 0.15)) # shadow
	pen.fill_circle(0, 0, br, Color("#5c3a1e"))
	pen.stroke_circle(0, 0, br, Color("#3a2210"), 1.0)
	# Texture specks
	for i in 3:
		var angle := (i / 3.0) * TAU + GameState.time * 0.5
		pen.fill_circle(cos(angle) * br * 0.4, sin(angle) * br * 0.4, 1.0, Color("#4a2e14"))
	pen.restore()

	# Beetle body
	pen.translate(x, y + bob)
	pen.scale(direction, 1.0)
	pen.scale(1.15, 1.15)

	# === LEGS ===
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var leg_x := (i - 1) * 5.0
			var leg_move := sin(leg_phase + i * 1.5 + side) * 2.5
			var knee_x := leg_x + side * 5.0
			var knee_y := 5.0
			pen.polyline(PackedVector2Array([Vector2(leg_x, side * 4.0),
				Vector2(knee_x + leg_move * 0.3, side * (4.0 + knee_y)),
				Vector2(leg_x + leg_move, side * (4.0 + knee_y + 3.0))]), Color("#2a1a08"), 1.5)
			pen.fill_circle(leg_x + leg_move, side * (4.0 + knee_y + 3.0), 0.8, Color("#1a1008"))

	# === ABDOMEN ===
	pen.fill_ellipse(-4, 0, 9, 7, Color("#9b7518"))
	pen.stroke_ellipse(-4, 0, 9, 7, Color("#6a5010"), 1.5)
	pen.line(-4, -7, -4, 7, Color("#b08820"), 1.2)
	pen.stroke_arc(-4, 0, 5, -PI * 0.7, -PI * 0.15, Util.rgb(255, 220, 120, 0.4), 2.5)

	# === THORAX ===
	pen.fill_ellipse(4, 0, 4, 5.5, Color("#3a2508"))
	pen.stroke_ellipse(4, 0, 4, 5.5, Color("#2a1a05"), 1.0)

	# === HEAD ===
	pen.fill_circle(11, 0, 8, Color("#4a3010"))
	pen.stroke_circle(11, 0, 8, Color("#2a1a05"), 1.0)

	# === HORNS ===
	for sgn: float in [-1.0, 1.0]:
		var horn := PackedVector2Array([Vector2(12, 6 * sgn), Vector2(11, 12 * sgn), Vector2(15, 10 * sgn), Vector2(14, 6 * sgn)])
		pen.fill_poly(horn, Color("#3a2508"))
		pen.stroke_poly(horn, Color("#2a1a05"), 1.0)

	# === EYES ===
	for sgn: float in [-1.0, 1.0]:
		pen.fill_ellipse(15, 3.5 * sgn, 3, 3.5, Color("#f5e6c8"))
	for sgn: float in [-1.0, 1.0]:
		pen.stroke_ellipse(15, 3.5 * sgn, 3, 3.5, Color("#2a1a05"), 0.7)
	for sgn: float in [-1.0, 1.0]:
		pen.fill_circle(15.5, 3.5 * sgn, 1.6, Color("#1a0f05"))
	pen.fill_circle(16.2, -4, 0.5, Color.WHITE)
	pen.fill_circle(16.2, 3, 0.5, Color.WHITE)
	pen.line(12, -6.5, 17, -5, Color("#1a0f05"), 1.8)
	pen.line(12, 6.5, 17, 5, Color("#1a0f05"), 1.8)

	# === MANDIBLES ===
	pen.polyline(Pen.quad(Vector2(18, -2), Vector2(22, -3.5), Vector2(21, -0.5), 10), Color("#2a1a05"), 1.8)
	pen.polyline(Pen.quad(Vector2(18, 2), Vector2(22, 3.5), Vector2(21, 0.5), 10), Color("#2a1a05"), 1.8)

	pen.restore()
