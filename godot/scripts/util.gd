# ═══════════════════════════════════════════════════════════════
# UTILITIES — ported from js/utils.js, plus a few helpers for matching
# JavaScript's number behaviour exactly.
# ═══════════════════════════════════════════════════════════════
class_name Util

static func rand(lo: float, hi: float) -> float:
	return randf() * (hi - lo) + lo

static func rand_range(r: Array) -> float:
	return rand(r[0], r[1])

static func rand_int(lo: int, hi: int) -> int:
	return int(floor(rand(lo, hi + 1)))

static func rand_from(arr: Array):
	return arr[int(floor(randf() * arr.size()))]

# Clamped lerp, like the JS one
static func lerpc(a: float, b: float, t: float) -> float:
	return a + (b - a) * maxf(0.0, minf(1.0, t))

static func dist(x1: float, y1: float, x2: float, y2: float) -> float:
	return sqrt((x2 - x1) * (x2 - x1) + (y2 - y1) * (y2 - y1))

static func point_in_circle(px: float, py: float, cx: float, cy: float, r: float) -> bool:
	return dist(px, py, cx, cy) <= r

# JS Math.round: halves round toward +infinity
static func js_round(x: float) -> float:
	return floor(x + 0.5)

# JS Math.log2 is exact for powers of two; log(x)/log(2) isn't always.
static func log2(x: float) -> float:
	var v := log(x) / log(2.0)
	var r := roundf(v)
	if absf(v - r) < 1e-9 and pow(2.0, r) == x:
		return r
	return v

# JS Number.prototype.toFixed(1)
static func fixed1(x: float) -> String:
	return "%.1f" % x

# CSS hsl(h, s%, l%) -> Color
static func hsl(h: float, s: float, l: float, a: float = 1.0) -> Color:
	s /= 100.0
	l /= 100.0
	var k := func(n: float) -> float: return fmod(n + h / 30.0, 12.0)
	var aa := s * minf(l, 1.0 - l)
	var f := func(n: float) -> float:
		var kn: float = k.call(n)
		return l - aa * maxf(-1.0, minf(minf(kn - 3.0, 9.0 - kn), 1.0))
	return Color(f.call(0.0), f.call(8.0), f.call(4.0), a)

# CSS rgb()/rgba() with 0-255 channels
static func rgb(r: float, g: float, b: float, a: float = 1.0) -> Color:
	return Color(r / 255.0, g / 255.0, b / 255.0, a)

static func move_toward_entity(e, tx: float, ty: float, dt: float, y_damping: float = 1.0) -> void:
	var d := dist(e.x, e.y, tx, ty)
	if d < 1.0:
		return
	e.x += (tx - e.x) / d * e.speed * dt
	e.y += (ty - e.y) / d * e.speed * dt * y_damping

static func find_nearest(entities: Array, x: float, y: float, range_px: float, filter_fn: Callable):
	var best = null
	var best_d := INF
	for e in entities:
		if not filter_fn.call(e):
			continue
		var d := dist(x, y, e.x, e.y)
		if d < range_px and d < best_d:
			best = e
			best_d = d
	return best

# 1234 → "1,234" (whole numbers only)
static func commas(n: int) -> String:
	var digits := str(absi(n))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if n < 0 else "") + digits + out

# 754.2 s → "12:34", 3725 s → "1:02:05"
static func clock(sec: float) -> String:
	var t := int(floor(sec))
	var h := t / 3600
	var m := (t % 3600) / 60
	var s := t % 60
	if h > 0:
		return "%d:%02d:%02d" % [h, m, s]
	return "%d:%02d" % [m, s]
