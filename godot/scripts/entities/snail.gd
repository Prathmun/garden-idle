# ═══════════════════════════════════════════════════════════════
# ENTITY: SNAIL — ported from js/entities/Snail.js
#
# HOMESICKNESS — the snail's charge is the farthest he's strayed from the
# pollen box this trip (a left-to-right high-water mark; walking home never
# raises it), counted in bands of the field. Each Homesick Heart level unlocks
# one band. At deposit the whole pack gets the multiplier, then charge resets.
# ═══════════════════════════════════════════════════════════════
class_name Snail
extends RefCounted

const BOX_CX := Config.BOX_X + Config.BOX_W / 2.0
const REACH := Config.CANVAS_W - Config.SNAIL_BAND_REACH_MARGIN - BOX_CX
const BAND := REACH / Config.SNAIL_BANDS

# His house is the pollen box. He waits just beside it when there's nothing to
# fetch — it's where he feels safe.
const HOME_X := Config.BOX_X + Config.BOX_W + Config.SNAIL_HOME_OFFSET
const HOME_Y := Config.GROUND_Y + 20.0

# Upgraded look — opalescent palette. The bright shell is concordant with the charge mechanic.
const SHELL_SEAFOAM := Color("#B8E4CC")
const SHELL_PEACH := Color("#E8C49A")
const SHELL_ROSE := Color("#E87BA0")
const SHELL_ICE := Color("#8FBDD4")
const SHELL_TEAL := Color("#3A5C5E")
const CHARGE_RGB := [215.0, 228.0, 255.0] # Moonlight

# Fetch range: px right of the box centre he'll go for pollen. Starts at
# SNAIL_START_BANDS bands, +1 band per Homesick Heart level. Once that covers
# every band the limit is lifted, so the last level reaches the true edge.
static func fetch_range_for(range_level: int) -> float:
	var bands := Config.SNAIL_START_BANDS + range_level
	return INF if bands >= Config.SNAIL_BANDS else bands * BAND

static func charge_col(a: float) -> Color:
	return Util.rgb(CHARGE_RGB[0], CHARGE_RGB[1], CHARGE_RGB[2], a)

# Spiral path the charge fills along, in unit coords (shell radius = 1)
static var _spiral := PackedVector2Array()
static func spiral_pts() -> PackedVector2Array:
	if _spiral.is_empty():
		var t_max := 3.4 * PI
		var th := 0.0
		while th <= t_max:
			var r := 0.08 + (0.82 - 0.08) * (th / t_max)
			_spiral.push_back(Vector2(-0.08 + cos(th + 0.8) * r, -0.08 + sin(th + 0.8) * r))
			th += 0.06
	return _spiral

var type := "snail"
var x: float
var y := HOME_Y
var state := "idle"
var target = null
var carrying := 0
var capacity := Config.SNAIL_CAPACITY + Economy.level("snail_capacity")
var speed := Config.SNAIL_SPEED * (1.0 + Economy.level("snail_speed") * 0.3)
var direction := 1.0 # 1=right, -1=left
var bob_phase := Util.rand(0, TAU)
var eye_phase := Util.rand(0, TAU)
var idle_timer := 0.0
var peak := 0.0 # homesickness: farthest px right of the box this trip
var dead := false

func _init(px: float) -> void:
	x = px

func range_level() -> int:
	return Economy.level("snail_range")

func charge_steps() -> int:
	return mini(range_level(), int(floor(peak / BAND)))

func multiplier() -> float:
	return 1.0 + charge_steps() * Economy.snail_step_value()

func update(dt: float) -> void:
	bob_phase += dt * 2.0
	eye_phase += dt * 1.5
	capacity = Config.SNAIL_CAPACITY + Economy.level("snail_capacity")
	speed = Config.SNAIL_SPEED * (1.0 + Economy.level("snail_speed") * 0.3)

	match state:
		"idle":
			idle_timer += dt * 1000.0
			if idle_timer > 200.0:
				idle_timer = 0.0
				find_pollen()
			# Nothing to do — head back to his house and wait there
			if state == "idle" and carrying == 0:
				var dx := HOME_X - x
				if absf(dx) > 2.0:
					direction = 1.0 if dx > 0.0 else -1.0
					Util.move_toward_entity(self, HOME_X, HOME_Y, dt, 0.3)
		"seeking":
			if target == null or target.dead or target.state != "grounded":
				state = "idle"
				target = null
			else:
				direction = 1.0 if target.x > x else -1.0
				Util.move_toward_entity(self, target.x, target.y, dt, 0.3)
				if Util.dist(x, y, target.x, target.y) < 8.0:
					pick_up()
		"carrying":
			# Head to pollen box
			var box_x := Config.BOX_X + Config.BOX_W / 2.0
			var box_y := Config.BOX_Y
			direction = 1.0 if box_x > x else -1.0
			Util.move_toward_entity(self, box_x, box_y, dt, 0.3)
			if Util.dist(x, y, box_x, box_y) < 15.0:
				deposit()

	# Homesickness high-water mark — the walk home never raises it
	peak = maxf(peak, x - BOX_CX)

func fetch_range() -> float:
	return fetch_range_for(range_level())

func in_range(p) -> bool:
	return p.x - BOX_CX < fetch_range()

func find_pollen() -> void:
	var t = Util.find_nearest(GameState.entities.pollen, x, y, Config.SNAIL_DETECT_RANGE,
		func(p): return p.state == "grounded" and in_range(p))
	if t == null:
		# Nothing left to fetch — go home with what he has
		if carrying > 0:
			state = "carrying"
		return
	target = t
	state = "seeking"

# He always collects to pack size. The old rule (charge past the threshold
# sends him home early) is kept behind Config.SNAIL_CHARGE_SENDS_HOME.
func should_head_home() -> bool:
	if carrying >= capacity:
		return true
	if Config.SNAIL_CHARGE_SENDS_HOME and carrying > 0:
		var lvl := range_level()
		return lvl > 0 and charge_steps() >= maxi(1, int(ceil(lvl * Config.SNAIL_RETURN_THRESHOLD)))
	return false

func pick_up() -> void:
	if target != null and target.state == "grounded":
		target.state = "carried"
		target.carried_by = self
		carrying += 1
		if should_head_home():
			state = "carrying"
		else:
			state = "idle" # look for more
			idle_timer = 0.0

func deposit() -> void:
	# Deposit all carried pollen — the whole pack gets the homesickness multiplier
	var carried: Array = GameState.entities.pollen.filter(func(p): return p.carried_by == self and not p.dead)
	var base := 0 # blue grains count for their value (v1.2)
	for p in carried:
		p.dead = true
		base += p.value()
	if carried.size() > 0:
		# Pays to one decimal — the bonus always counts. Per-band values are exact
		# tenths and pack size is whole, so rounding here loses nothing.
		var mult := multiplier()
		var bands := charge_steps()
		var amount := Economy.round_pollen(base * mult)
		Economy.add_pollen(amount, "snail")
		var crit = null
		if bands > 0:
			crit = Effects.spawn_turn_in_crit(Economy.round_pollen(amount - base), mult, bands)
		GameLog.event("deposit", { "pack": carried.size(), "mult": mult, "bands": bands,
			"gain": amount, "crit": crit != null, "peak": int(round(peak)) })
	GameState.pollen_box_wiggle = 0.3
	carrying = 0
	peak = 0.0 # charge resets on deposit
	state = "idle"
	target = null
	idle_timer = 0.0

# ── drawing ────────────────────────────────────────────────────
static func grain_dot(pen: Pen, gx: float, gy: float, r: float, glow_a: float) -> void:
	if glow_a > 0.0:
		pen.glow(gx, gy, r, r * 2.2, Color(1.0, 220 / 255.0, 50 / 255.0, glow_a))
	pen.fill_circle(gx, gy, r, Color("#FFD700"))
	pen.stroke_circle(gx, gy, r, Util.rgb(200, 160, 0, 0.6), maxf(0.5, r * 0.18))

static func charge_dot(pen: Pen, gx: float, gy: float, r: float, glow_a: float) -> void:
	if glow_a > 0.0:
		pen.glow(gx, gy, r, r * 2.2, charge_col(glow_a))
	pen.fill_circle(gx, gy, r, charge_col(1.0))
	pen.stroke_circle(gx, gy, r, Util.rgb(118, 125, 140, 0.7), maxf(0.5, r * 0.18))

# Banded opalescent shell
static func draw_opal_shell(pen: Pen, r: float) -> void:
	pen.fill_circle(0, 0, r, SHELL_SEAFOAM)
	var bands := [
		[0.72, SHELL_PEACH, 0.35, 5.9],
		[0.50, SHELL_ICE, 0.65, 5.5],
		[0.30, SHELL_PEACH, 0.45, 5.1],
	]
	for b in bands:
		pen.stroke_arc(-r * 0.08, -r * 0.08, r * b[0], b[2], b[3], b[1], r * 0.17, true)
	pen.stroke_circle(0, 0, r, SHELL_TEAL, maxf(1.0, r * 0.11))
	pen.fill_circle(-r * 0.08, -r * 0.08, r * 0.14, SHELL_ROSE)

# Charge meter: moonlight spiral that fills with charge, pulsing at max
static func draw_charge_spiral(pen: Pen, r: float, t: float, fill: float) -> void:
	if fill <= 0.001:
		return
	var pts := spiral_pts()
	var is_max := fill >= 0.999
	var lots := fill >= 0.65
	var last := maxi(1, int(floor(pts.size() * fill)))
	var pulse := 0.6 + 0.4 * sin(t * 5.0) if is_max else 0.85
	var line := PackedVector2Array()
	for i in last:
		line.push_back(pts[i] * r)
	if line.size() > 1:
		pen.polyline(line, charge_col(pulse), r * 0.09, true)
	var lp := pts[last - 1]
	charge_dot(pen, lp.x * r, lp.y * r, r * 0.09, 0.6)
	if lots and not is_max:
		var pi_ := int(floor((fmod(t, 2.2) / 2.2) * last))
		var pp := pts[mini(pi_, last - 1)]
		pen.fill_circle(pp.x * r, pp.y * r, r * 0.07, Color(1, 1, 1, 0.8))

func render(pen: Pen) -> void:
	pen.save()
	var bob := sin(bob_phase) * 1.0
	pen.translate(x, y + bob)
	pen.scale(direction, 1.0)
	var t: float = GameState.time
	var lvl := range_level()

	if lvl > 0:
		# Upgraded look: banded opalescent shell, moonlight charge spiral inside it
		var fill := float(charge_steps()) / lvl
		pen.save()
		pen.translate(0, -6)
		draw_opal_shell(pen, 10.0)
		draw_charge_spiral(pen, 10.0, t, fill)
		pen.restore()
		if fill >= 0.999:
			pen.stroke_circle(0, -6, 11.4, charge_col(0.4 + 0.3 * sin(t * 6.0)), 1.4)
	else:
		# Base look: spiral shell using arcs
		pen.fill_circle(0, -6, 10, Color("#c4956a"))
		pen.stroke_circle(0, -6, 10, Color("#8b6b4a"), 1.5)
		pen.stroke_arc(-1, -7, 6, 0.5, PI * 1.8, Color("#a07850"), 1.0)
		pen.stroke_arc(-1, -7, 3, 0.5, PI * 1.5, Color("#a07850"), 1.0)

	# Pack tower — always a tower: carried grains stacked and wobbling above the shell
	for i in carrying:
		var wob := sin(t * 3.0 + i * 1.9) * (0.8 + i * 0.25)
		grain_dot(pen, wob, -19.0 - i * 4.6, 2.1, 0.3)

	# Body
	pen.fill_ellipse(8, 0, 10, 5, Color("#d4b896"))
	# Head
	pen.fill_circle(16, -2, 4, Color("#c4a882"))
	# Eyestalks
	var ew := sin(eye_phase) * 1.0
	pen.line(15, -4, 13 + ew, -12, Color("#b09070"), 1.5)
	pen.line(18, -4, 20 + ew, -12, Color("#b09070"), 1.5)
	# Eyes
	pen.fill_circle(13 + ew, -12, 1.5, Color("#333333"))
	pen.fill_circle(20 + ew, -12, 1.5, Color("#333333"))
	pen.restore()
