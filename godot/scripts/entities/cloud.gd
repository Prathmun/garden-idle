# ═══════════════════════════════════════════════════════════════
# ENTITY: CLOUD — ported from js/entities/Cloud.js
# The canvas fills four overlapping circles as one path, so overlaps don't
# double up the alpha. Here the circles are merged into one outline once.
# ═══════════════════════════════════════════════════════════════
class_name Cloud
extends RefCounted

static var _shape: Array = []

var x := -100.0
var y := Util.rand(30, Config.GROUND_Y * 0.4)
var speed := Util.rand(10, 25)
var scale := Util.rand(0.5, 1.2)
var alpha := Util.rand(0.2, 0.5)

static func shape() -> Array:
	if _shape.is_empty():
		var circles := [[0.0, 0.0, 20.0], [18.0, -5.0, 15.0], [-15.0, 2.0, 14.0], [8.0, 8.0, 12.0]]
		var merged: Array = [Pen.ellipse_points(0, 0, 20, 20, 0, 0, TAU, 48)]
		for i in range(1, circles.size()):
			var c: Array = circles[i]
			var next: Array = []
			var poly := Pen.ellipse_points(c[0], c[1], c[2], c[2], 0, 0, TAU, 48)
			for m in merged:
				var res := Geometry2D.merge_polygons(m, poly)
				# keep the outer outline: the biggest polygon (any others are holes)
				var best := -1.0
				for r in res:
					var area := absf(_area(r))
					if area > best:
						best = area
						poly = r
			merged = [poly]
		_shape = merged
	return _shape

static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		var q := p[(i + 1) % p.size()]
		a += p[i].x * q.y - q.x * p[i].y
	return a * 0.5

func update(dt: float) -> bool:
	x += speed * dt
	return x < Config.CANVAS_W + 100.0

func render(pen: Pen) -> void:
	pen.save()
	pen.alpha = alpha
	pen.translate(x, y)
	pen.scale(scale, scale)
	for poly in shape():
		pen.fill_poly(poly, Color.WHITE)
	pen.restore()
