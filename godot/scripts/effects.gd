# ═══════════════════════════════════════════════════════════════
# SNAIL TURN-IN CRIT — when a deposit carries a distance bonus, a brief burst
# of shell-coloured sparks at the box and a floating "+gain ×mult". Grows with
# the bands crossed that trip. He works in the background all game, so it stays
# short and small. Not saved: effects are purely visual.
# Ported from js/effects.js.
# ═══════════════════════════════════════════════════════════════
class_name Effects

static var list: Array = []

const SPARK_COLORS := [Color("#B8E4CC"), Color("#E8C49A"), Color("#E87BA0"), Color("#8FBDD4")] # V1.1 opalescent shell
const GAIN_COLOR := Color("#FFE082")  # pollen gold, same as the box count
const MULT_COLOR := Color("#F7B3CB")  # light shell rose
const OUTLINE := Color(60 / 255.0, 40 / 255.0, 20 / 255.0, 0.75)

# Size of the effect for a trip that crossed `bands` band lines (1+)
static func crit_scale(bands: int) -> Dictionary:
	return {
		"sparks": 3 + 2 * bands,
		"ring": 10.0 + 5.0 * bands,         # px, burst ring max radius
		"font": 10 + bands,                 # px
		"duration": 0.9 + 0.1 * bands,      # s
	}

static func spawn_turn_in_crit(gain: float, mult: float, bands: int):
	if not (bands > 0) or not (mult > 1.0):
		return null # ×1 deposits play nothing
	var s := crit_scale(bands)
	var cx := Config.BOX_X + Config.BOX_W / 2.0
	var cy := Config.BOX_Y - 6.0
	var sparks: Array = []
	for i in s.sparks:
		var a: float = -PI * (0.1 + 0.8 * (i + Util.rand(0.2, 0.8)) / s.sparks) # upward fan
		var v: float = Util.rand(35, 55) + 8.0 * bands
		sparks.push_back({ "vx": cos(a) * v, "vy": sin(a) * v, "color": SPARK_COLORS[i % SPARK_COLORS.size()] })
	var fx := s.duplicate()
	fx.merge({ "kind": "turnInCrit", "t": 0.0, "cx": cx, "cy": cy, "bands": bands, "gain": gain, "mult": mult,
		"text": "+%s ×%s" % [Economy.format_pollen(gain), Util.fixed1(mult)], "sparkList": sparks })
	list.push_back(fx)
	return fx

static func update(dt: float) -> void:
	for fx in list:
		fx.t += dt
	list = list.filter(func(fx): return fx.t < fx.duration)

static func render(pen: Pen) -> void:
	for fx in list:
		var p: float = fx.t / fx.duration
		pen.save()

		# Burst ring — first 40% of the effect
		var rp := minf(1.0, fx.t / (fx.duration * 0.4))
		if rp < 1.0:
			pen.stroke_circle(fx.cx, fx.cy, fx.ring * (0.3 + 0.7 * rp), Util.rgb(232, 123, 160, 0.7 * (1.0 - rp)), 1.5)

		# Sparks — fly out and fade over the first 60%
		var sp := minf(1.0, fx.t / (fx.duration * 0.6))
		if sp < 1.0:
			pen.alpha = 1.0 - sp
			for s in fx.sparkList:
				var x: float = fx.cx + s.vx * fx.t
				var y: float = fx.cy + s.vy * fx.t + 40.0 * fx.t * fx.t # a little gravity
				pen.fill_circle(x, y, 1.8, s.color)
			pen.alpha = 1.0

		# Floating "+gain ×mult" — rises, holds, fades in the last 40%
		var a := 1.0 if p < 0.6 else 1.0 - (p - 0.6) / 0.4
		var ty: float = fx.cy - 14.0 - 20.0 * minf(1.0, p * 1.6)
		pen.alpha = maxf(0.0, a)
		var parts: PackedStringArray = fx.text.split(" ")
		var size: int = fx.font
		var gw := Pen.text_width(parts[0] + " ", size, true)
		var total := gw + Pen.text_width(parts[1], size, true)
		var x0 := maxf(2.0, fx.cx - total / 2.0)
		pen.text_outline(parts[0], x0, ty, size, OUTLINE, 4, true)
		pen.text(parts[0], x0, ty, size, GAIN_COLOR, "left", true)
		pen.text_outline(parts[1], x0 + gw, ty, size, OUTLINE, 4, true)
		pen.text(parts[1], x0 + gw, ty, size, MULT_COLOR, "left", true)
		pen.restore()
