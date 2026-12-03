# ═══════════════════════════════════════════════════════════════
# ENTITY: FLOWER — ported from js/entities/Flower.js
# ═══════════════════════════════════════════════════════════════
class_name Flower
extends RefCounted

var type := "flower"
var x: float
var y: float # base of stem (on ground)
var petals: int
var max_petals: int
var petal_blue: Array = [] # one flag per petal slot, rolled at sprouting (v1.2)

# Parameterized appearance
var stem_height := Util.rand_range(Config.FLOWER_STEM_HEIGHT)
var stem_curve := Util.rand(-15, 15)
var head_radius := Util.rand_range(Config.FLOWER_HEAD_RADIUS)
var petal_length := Util.rand_range(Config.FLOWER_PETAL_LENGTH)
var petal_width := petal_length * Util.rand(0.35, 0.5)
var leaf_positions: Array = []
# Color variation
var hue := Util.rand(45, 60)
var sat := Util.rand(70, 100)
var lit := Util.rand(85, 97)
var center_rgb: Array
var center_dying_rgb: Array

# Growth state
var state := "growing"
var growth_progress := 0.0
var growth_time: float
var growth_elapsed := 0.0
var growth_hp := 2 # growing plants can take 2 bites before dying

# Maturity animation
var maturity_duration := Util.rand_range(Config.MATURITY_ANIM_DURATION)
var maturity_elapsed := 0.0
var maturity_petals_revealed := 0

var stem_color_t := 0.0 # 0 = light green, 1 = dark green

# Mature state
var petal_drop_timer := 0.0
var petal_drop_interval := Util.rand_range(Config.PETAL_DROP_INTERVAL)

# Death animation
var death_elapsed := 0.0
var death_duration := 800.0
var death_phase := "pulse" # "pulse" then "break"

var dead := false
var shake_amount := 0.0
var shake_decay := 0.0

# Health — set live by crowding (spacing.gd); slows the whole life cycle
var health := 1.0
var target_health := 1.0
var crowd := 0.0
var health_primed := false

func _init(px: float, py: float, petal_count: int) -> void:
	x = px
	y = py
	petals = petal_count
	max_petals = petal_count
	var chance := Economy.blue_chance()
	for i in petal_count:
		petal_blue.push_back(chance > 0.0 and randf() < chance)
	var leaf_count := int(floor(Util.rand(1, 3)))
	for i in leaf_count:
		leaf_positions.push_back({
			"t": Util.rand(0.25, 0.7),
			"side": 1.0 if randf() > 0.5 else -1.0,
			"size": Util.rand(6, 10),
		})
	# Center color swaps blue post-first-prestige. Captured at construction
	# so a mid-life prestige doesn't recolor existing flowers.
	if GameState.prestige > 0:
		center_rgb = Config.FLOWER_CENTER_PRESTIGE_RGB
		center_dying_rgb = Config.FLOWER_CENTER_PRESTIGE_DYING_RGB
	else:
		center_rgb = Config.FLOWER_CENTER_BASE_RGB
		center_dying_rgb = Config.FLOWER_CENTER_BASE_DYING_RGB
	growth_time = Util.rand_range(Config.GROWTH_TIME) / (1.0 + Economy.level("growth_speed") * 0.2)

# 0 = healthy colours, 1 = fully drab (at the health floor)
func drab() -> float:
	return clampf((1.0 - health) / (1.0 - Config.HEALTH_FLOOR), 0.0, 1.0)

func growth_display() -> float:
	return growth_progress if state == "growing" else 1.0

func head_x() -> float:
	return x + stem_curve * growth_display()

func head_y() -> float:
	return y - stem_height * growth_display()

func stem_color() -> Color:
	# Crowded stems drift toward olive
	var d := drab() * 0.75
	var r := Util.js_round(Util.lerpc(Util.lerpc(144, 34, stem_color_t), 128, d))
	var g := Util.js_round(Util.lerpc(Util.lerpc(238, 139, stem_color_t), 120, d))
	var b := Util.js_round(Util.lerpc(Util.lerpc(144, 34, stem_color_t), 78, d))
	return Util.rgb(r, g, b)

func depth_scale() -> float:
	return Util.lerpc(0.8, 1.0, (y - Config.GROUND_Y) / Config.GROUND_H)

func update(dt: float) -> void:
	# Shake decay
	if shake_amount > 0.0:
		shake_decay += dt
		shake_amount = maxf(0.0, shake_amount - dt * 15.0)

	# Ease toward crowding health so plants wilt / perk up gradually
	health += (target_health - health) * minf(1.0, dt * 1.2)
	var hdt := dt * health # crowding slows growth, maturing and petal drop

	match state:
		"growing":
			growth_elapsed += hdt * 1000.0
			growth_progress = clampf(growth_elapsed / growth_time, 0.0, 1.0)
			if growth_progress >= 1.0:
				state = "maturing"
				maturity_elapsed = 0.0
				maturity_petals_revealed = 0
		"maturing":
			maturity_elapsed += hdt * 1000.0
			var mat_t := clampf(maturity_elapsed / maturity_duration, 0.0, 1.0)
			maturity_petals_revealed = int(floor(mat_t * petals))
			stem_color_t = mat_t
			if maturity_elapsed >= maturity_duration:
				state = "mature"
				maturity_petals_revealed = petals
				stem_color_t = 1.0
				petal_drop_timer = 0.0
		"mature":
			stem_color_t = 1.0
			# Natural petal drop
			petal_drop_timer += hdt * 1000.0
			if petal_drop_timer >= petal_drop_interval:
				petal_drop_timer = 0.0
				petal_drop_interval = Util.rand_range(Config.PETAL_DROP_INTERVAL)
				drop_petal("natural")
		"dying":
			death_elapsed += dt * 1000.0
			if death_phase == "pulse" and death_elapsed >= death_duration * 0.5:
				death_phase = "break"
				spawn_debris()
			if death_elapsed >= death_duration:
				dead = true

# Roll for a seed drop on final petal loss. Post-first-prestige only; chance
# scales with prestige level. Any cause qualifies (natural or AFID).
func roll_seed_drop(cause: String) -> void:
	var chance := Economy.seed_drop_chance()
	if chance <= 0.0:
		return
	if randf() >= chance:
		return
	var sx := x + Util.rand(-30, 30)
	GameState.entities.seeds.push_back(Seed.new(sx, head_y()))
	GameLog.economy("seed-drop", 1, cause)

func _start_dying() -> void:
	state = "dying"
	death_elapsed = 0.0
	death_phase = "pulse"

func is_blue(i: int) -> bool:
	return i >= 0 and i < petal_blue.size() and petal_blue[i]

func blue_petal_count() -> int:
	var n := 0
	for i in petals:
		if is_blue(i):
			n += 1
	return n

func drop_petal(cause: String) -> void:
	if petals <= 0:
		return
	petals -= 1
	# Spawn pollen from this flower's head; a blue petal drops blue pollen
	var angle := (TAU / (petals + 1)) * petals
	var px := head_x() + cos(angle) * petal_length * 0.5
	var py := head_y() + sin(angle) * petal_length * 0.5
	var grain := Pollen.new(px, py, cause)
	grain.blue = is_blue(petals)
	GameState.entities.pollen.push_back(grain)
	if petals <= 0:
		roll_seed_drop(cause)
		_start_dying()

func remove_petal(cause: String = "") -> void:
	# Growing flowers have HP instead of petals
	if state == "growing":
		growth_hp -= 1
		shake_amount = 6.0
		shake_decay = 0.0
		var c := cause if cause else "afid-seedling"
		GameLog.economy("destroyed", 1, c)
		if growth_hp <= 0:
			roll_seed_drop(c)
			_start_dying()
		return
	if petals <= 0:
		return
	petals -= 1
	shake_amount = 4.0
	shake_decay = 0.0
	var c2 := cause if cause else "afid"
	GameLog.economy("destroyed", 1, c2)
	if petals <= 0:
		roll_seed_drop(c2)
		_start_dying()

func spawn_debris() -> void:
	var s := depth_scale()
	var hx := head_x()
	var hy := head_y()
	# Stem segments
	for i in 3:
		var t := i / 3.0
		GameState.entities.debris.push_back(Debris.new(Util.lerpc(x, hx, t), Util.lerpc(y, hy, t), "stem", s))
	# Leaves
	for leaf in leaf_positions:
		var lx: float = Util.lerpc(x, hx, leaf.t) + leaf.side * 8.0
		var ly: float = Util.lerpc(y, hy, leaf.t)
		GameState.entities.debris.push_back(Debris.new(lx, ly, "leaf", s))
	# Center
	GameState.entities.debris.push_back(Debris.new(hx, hy, "center", s))

# A click skips a share of the time left. While maturing (v1.2), the same
# share comes off the maturing time.
func encourage_growth() -> void:
	var boost := Economy.click_growth_boost()
	if state == "growing":
		growth_elapsed += (growth_time - growth_elapsed) * boost
	elif state == "maturing":
		maturity_elapsed += (maturity_duration - maturity_elapsed) * boost

func hit_test_head(px: float, py: float) -> bool:
	var r := (head_radius + petal_length) * depth_scale()
	return Util.dist(px, py, head_x(), head_y()) <= r

func hit_test_stem(px: float, py: float) -> bool:
	# Simple bounding box around stem base
	var s := depth_scale()
	var w := 12.0 * s
	var h := 20.0 * s
	return px >= x - w and px <= x + w and py >= y - h and py <= y

func render(pen: Pen) -> void:
	if state == "dying" and death_phase == "break":
		return
	var s := depth_scale()
	pen.save()

	# Shake offset
	var shake_x := 0.0
	if shake_amount > 0.0:
		shake_x = sin(shake_decay * 40.0) * shake_amount

	var gd := growth_display()
	var base_x := x + shake_x
	var base_y := y
	var hx := base_x + stem_curve * gd
	var hy := base_y - stem_height * gd
	var stem_col := stem_color()

	# Stem
	var stem_pts := Pen.quad(Vector2(base_x, base_y),
		Vector2(base_x + stem_curve * 0.5 * gd, Util.lerpc(base_y, hy, 0.5)), Vector2(hx, hy), 18)
	pen.polyline(stem_pts, stem_col, 3.0 * s, true)

	# Striations: dark bands across the stem, fading in as the plant approaches maximally unhappy
	var dr := drab()
	if dr > 0.02:
		pen.dashed(stem_pts, Util.rgb(92, 70, 28, 0.85 * pow(dr, 1.5)), 3.0 * s, 2.0 * s, 3.0 * s)

	# Leaves
	if gd > 0.3:
		var leaf_opacity := clampf((gd - 0.3) / 0.3, 0.0, 1.0)
		for leaf in leaf_positions:
			if gd < leaf.t:
				continue
			var lt: float = leaf.t * gd
			var lx := Util.lerpc(base_x, hx, lt) + shake_x * 0.5
			var ly := Util.lerpc(base_y, hy, lt)
			var side: float = leaf.side
			var size: float = leaf.size
			pen.save()
			pen.alpha *= leaf_opacity
			pen.translate(lx, ly)
			pen.rotate(side * 0.8)
			pen.scale(s, s)
			var pts := Pen.quad(Vector2.ZERO, Vector2(side * size, -size * 0.6), Vector2(side * size * 0.5, -size), 10)
			pts.append_array(Pen.quad_points(Vector2(side * size * 0.5, -size), Vector2(0, -size * 0.4), Vector2.ZERO, 10))
			pts.remove_at(pts.size() - 1) # closing point duplicates the start
			pen.fill_poly(pts, stem_col)
			pen.restore()

	# Only draw head if growth is sufficient
	if gd > 0.7:
		var head_opacity := clampf((gd - 0.7) / 0.3, 0.0, 1.0)
		pen.alpha *= head_opacity

		# Bud is smaller during growing phase, scales up to full at maturing
		var bud_scale := Util.lerpc(0.3, 0.7, clampf((gd - 0.7) / 0.3, 0.0, 1.0)) if state == "growing" else 1.0
		var hr := head_radius * s * bud_scale
		var pl := petal_length * s
		var pw := petal_width * s

		# Death pulse effect
		var center_scale := 1.0
		var center_color_shift := 0.0
		if state == "dying" and death_phase == "pulse":
			var t := death_elapsed / (death_duration * 0.5)
			center_scale = 1.0 - t * 0.5
			center_color_shift = t

		# Maturity pulse effect
		var mat_pulse := 0.0
		if state == "maturing":
			var per := maturity_duration / max_petals
			var pulse_t := fmod(maturity_elapsed, per) / per
			mat_pulse = sin(pulse_t * PI) * 3.0 * s

		# Petals — crowded plants lose saturation and a little lightness
		var petal_fill := Util.hsl(hue, sat * (1.0 - 0.85 * dr), lit - 14.0 * dr) if dr > 0.0 else Util.hsl(hue, sat, lit)
		# Blue petals: cyan, dulled the same way, with a slow glow (v1.2)
		var blue_fill := Config.BLUE_COLOR.lerp(Color(0.55, 0.62, 0.6), 0.6 * dr)
		var blue_pulse := 0.5 + 0.5 * sin(GameState.time * 1.6 + x * 0.05)
		var petals_to_draw := 0
		if state == "maturing":
			petals_to_draw = maturity_petals_revealed + 1
		elif state != "growing":
			petals_to_draw = petals
		# Continuous maturity progress for smooth petal growth
		var mat_progress: float = clampf(maturity_elapsed / maturity_duration, 0.0, 1.0) * petals if state == "maturing" else float(petals)
		for i in mini(petals_to_draw, max_petals):
			# Each petal's individual growth: 0 = just starting, 1 = fully grown
			var petal_growth := clampf(mat_progress - i, 0.0, 1.0) if state == "maturing" else 1.0
			if petal_growth <= 0.0:
				continue
			var grow_ease := petal_growth * (2.0 - petal_growth) # ease-out
			var ppl := pl * grow_ease
			var ppw := pw * grow_ease
			var p_dist := (hr + ppl * 0.3 + mat_pulse) * grow_ease
			var angle := (TAU / max_petals) * i - PI / 2.0
			var px := hx + cos(angle) * p_dist
			var py := hy + sin(angle) * p_dist
			if is_blue(i):
				var g: Array = Config.BLUE_GLOW_RGB
				var gr := ppl * 0.4 * (1.0 + 0.15 * blue_pulse)
				if gr > 1.0: # fixed blur-to-size ratio keeps it to one cached glow texture
					pen.glow(px, py, gr, gr * 1.5, Util.rgb(g[0], g[1], g[2], 0.2 + 0.25 * blue_pulse))
				pen.fill_ellipse(px, py, ppl * 0.5, ppw * 0.5, blue_fill, angle)
				pen.stroke_ellipse(px, py, ppl * 0.5, ppw * 0.5, Util.rgb(40, 150, 170, 0.45), 0.5, angle)
			else:
				pen.fill_ellipse(px, py, ppl * 0.5, ppw * 0.5, petal_fill, angle)
				pen.stroke_ellipse(px, py, ppl * 0.5, ppw * 0.5, Util.rgb(200, 180, 100, 0.3), 0.5, angle)

		# Center — crowded centers dull toward grey-brown
		var cr := hr * center_scale + mat_pulse * 0.5
		var dm := dr * 0.7
		var b_r := Util.lerpc(center_rgb[0], 140, dm)
		var b_g := Util.lerpc(center_rgb[1], 120, dm)
		var b_b := Util.lerpc(center_rgb[2], 90, dm)
		var c_r := Util.js_round(Util.lerpc(b_r, center_dying_rgb[0], center_color_shift))
		var c_g := Util.js_round(Util.lerpc(b_g, center_dying_rgb[1], center_color_shift))
		var c_b := Util.js_round(Util.lerpc(b_b, center_dying_rgb[2], center_color_shift))
		pen.fill_circle(hx, hy, maxf(1.0, cr), Util.rgb(c_r, c_g, c_b))
		pen.stroke_circle(hx, hy, maxf(1.0, cr), Color(0, 0, 0, 0.15), 1.0)

	pen.restore()
