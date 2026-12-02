# ═══════════════════════════════════════════════════════════════
# ENTITY: DEBRIS — ported from js/entities/Debris.js
# ═══════════════════════════════════════════════════════════════
class_name Debris
extends RefCounted

var type := "debris"
var x: float
var y: float
var kind: String # "stem", "leaf", "center"
var scale := 1.0
var vx := Util.rand(-30, 30)
var vy := Util.rand(-40, 10)
var gravity := 120.0
var rotation := Util.rand(0, TAU)
var rot_speed := Util.rand(-3, 3)
var alpha := 1.0
var fade_speed := Util.rand(1.2, 2.0)
var dead := false

func _init(px: float, py: float, k: String, s: float = 1.0) -> void:
	x = px
	y = py
	kind = k
	scale = s if s else 1.0

func update(dt: float) -> void:
	x += vx * dt
	vy += gravity * dt
	y += vy * dt
	rotation += rot_speed * dt
	alpha -= fade_speed * dt
	if alpha <= 0.0:
		dead = true

func render(pen: Pen) -> void:
	pen.save()
	pen.alpha = maxf(0.0, alpha)
	pen.translate(x, y)
	pen.rotate(rotation)
	pen.scale(scale, scale)
	match kind:
		"stem":
			pen.line(-5, 0, 5, 0, Color("#228B22"), 3.0)
		"leaf":
			pen.fill_ellipse(0, 0, 5, 3, Color("#228B22"))
		"center":
			pen.fill_circle(0, 0, 5, Color("#8B6914"))
	pen.restore()
