# ═══════════════════════════════════════════════════════════════
# ENTITY: POLLEN — ported from js/entities/Pollen.js
# ═══════════════════════════════════════════════════════════════
class_name Pollen
extends RefCounted

const FILL := Color("#FFD700")

var type := "pollen"
var x: float
var y: float
var source: String
var blue := false # from a blue petal: worth Economy.blue_pollen_value() (v1.2)
var fall_speed := Util.rand_range(Config.POLLEN_FALL_SPEED)
var drift_x := Util.rand_range(Config.POLLEN_DRIFT)
var drift_phase := Util.rand(0, TAU)
var target_y := Config.GROUND_Y + Util.rand(5, Config.GROUND_H * 0.6)
var dead := false
var ground_time := 0.0
var glow := Util.rand(0.3, 0.7)
var glow_dir := 1.0
var state := "falling"

# For snail carry
var carried_by = null
# For collection animation
var collect_target = null
var collect_speed := 300.0

# For bounce-then-fly (player click only)
var bounce_vy := 0.0
var bounce_origin_y := 0.0
var bounce_gravity := 600.0
var bounce_peaked := false
var flash_timer := 0.0

# Emit: small ballistic pop (e.g. released from grass)
var emit_vx := 0.0
var emit_vy := 0.0
var emit_gravity := 600.0

func _init(px: float, py: float, src: String, emit := false) -> void:
	x = px
	y = py
	source = src
	# Roughly 1/3 of the collection-bounce impulse so it feels like a seed shake, not a launch.
	if emit:
		state = "emitting"
		emit_vx = Util.rand(-50, 50)
		emit_vy = -Util.rand(50, 75)

func update(dt: float) -> void:
	# Flash decay
	if flash_timer > 0.0:
		flash_timer -= dt
	# Glow pulse
	glow += glow_dir * dt * 0.8
	if glow > 0.7: glow_dir = -1.0
	if glow < 0.3: glow_dir = 1.0

	match state:
		"falling":
			drift_phase += dt * 2.0
			x += (drift_x + sin(drift_phase) * 10.0) * dt
			y += fall_speed * dt
			if y >= target_y:
				y = target_y
				state = "grounded"
		"emitting":
			emit_vy += emit_gravity * dt
			x += emit_vx * dt
			y += emit_vy * dt
			if emit_vy > 0.0 and y >= target_y:
				y = target_y
				state = "grounded"
		"grounded":
			ground_time += dt * 1000.0
		"bouncing":
			# Pop up, arc, then fly to box
			bounce_vy += bounce_gravity * dt
			y += bounce_vy * dt
			if bounce_vy > 0.0 and not bounce_peaked:
				bounce_peaked = true
			if bounce_peaked and y >= bounce_origin_y:
				y = bounce_origin_y
				state = "collecting"
		"collecting":
			if collect_target == null:
				dead = true
				return
			var tx: float = collect_target.x
			var ty: float = collect_target.y
			var d := Util.dist(x, y, tx, ty)
			if d < 5.0:
				dead = true
				if collect_target.type == "box":
					if blue:
						Economy.add_pollen(Economy.blue_pollen_value(), "collected-blue")
					else:
						Economy.add_pollen(1, "collected")
					GameState.pollen_box_wiggle = 0.3
			else:
				var step := collect_speed * dt
				x += (tx - x) / d * step
				y += (ty - y) / d * step
		"carried":
			if carried_by == null:
				state = "grounded"
				return
			x = carried_by.x
			y = carried_by.y - 10.0

func collect(target: Dictionary) -> bool:
	if state == "grounded" or state == "falling" or state == "emitting":
		state = "bouncing"
		collect_target = target
		bounce_origin_y = y
		bounce_vy = -Util.rand(150, 220)
		bounce_peaked = false
		flash_timer = 0.1
		return true
	return false

func value() -> int:
	return Economy.blue_pollen_value() if blue else 1

func render(pen: Pen) -> void:
	if state == "carried":
		return # shown as the snail's pollen tower
	var r := Config.POLLEN_RADIUS
	if blue:
		_render_blue(pen, r)
		return
	if Config.POLLEN_GLOW:
		pen.glow(x, y, r, 6.0, Color(1.0, 220 / 255.0, 50 / 255.0, glow))
	# White flash on collection click
	if flash_timer > 0.0:
		pen.fill_circle(x, y, r + 3.0, Color(1, 1, 1, clampf(flash_timer / 0.1, 0.0, 1.0)))
	pen.fill_circle(x, y, r, FILL)
	pen.stroke_circle(x, y, r, Util.rgb(200, 160, 0, 0.5), 0.5)

# Blue pollen: cyan, with a slower, wider glow that breathes (v1.2)
func _render_blue(pen: Pen, r: float) -> void:
	var pulse := 0.5 + 0.5 * sin(GameState.time * 1.6 + drift_phase)
	var g: Array = Config.BLUE_GLOW_RGB
	var gr := r * (1.4 + 0.4 * pulse)
	pen.glow(x, y, gr, gr * 2.0, Util.rgb(g[0], g[1], g[2], 0.55 + 0.4 * pulse))
	if flash_timer > 0.0:
		pen.fill_circle(x, y, r + 3.0, Color(1, 1, 1, clampf(flash_timer / 0.1, 0.0, 1.0)))
	pen.fill_circle(x, y, r, Config.BLUE_COLOR)
	pen.fill_circle(x - r * 0.3, y - r * 0.3, r * 0.35, Color(1, 1, 1, 0.55))
	pen.stroke_circle(x, y, r, Util.rgb(30, 140, 160, 0.6), 0.5)
