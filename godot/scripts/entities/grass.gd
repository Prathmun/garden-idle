# ═══════════════════════════════════════════════════════════════
# ENTITY: GRASS — ported from js/entities/Grass.js
# Ambient rescue. Spawns one at a time with a min-radius exclusion.
# Click a growing tuft to hurry it along (same boost as flowers, Green Thumb
# included); click a mature tuft to drop a single pollen and remove it.
# ═══════════════════════════════════════════════════════════════
class_name Grass
extends RefCounted

var type := "grass"
var x: float
var y: float # base on ground
var state := "growing"
var grow_time := Util.rand_range(Config.GRASS_GROW_TIME)
var grow_elapsed := 0.0
var height := Util.rand_range(Config.GRASS_HEIGHT)
var dead := false
var shake_amount := 0.0
var blades: Array = []
var color: Color

func _init(px: float, py: float) -> void:
	x = px
	y = py
	var blade_count := 3 + int(floor(randf() * 3))
	for i in blade_count:
		blades.push_back({
			"angle": Util.rand(-0.45, 0.45),
			"lengthMul": Util.rand(0.7, 1.0),
			"offsetX": Util.rand(-4, 4),
		})
	color = Util.hsl(Util.rand(85, 120), Util.rand(45, 70), Util.rand(28, 42))

func growth_progress() -> float:
	return clampf(grow_elapsed / grow_time, 0.0, 1.0) if state == "growing" else 1.0

func depth_scale() -> float:
	return Util.lerpc(0.8, 1.0, (y - Config.GROUND_Y) / Config.GROUND_H)

func update(dt: float) -> void:
	if shake_amount > 0.0:
		shake_amount = maxf(0.0, shake_amount - dt * 15.0)
	if state == "growing":
		grow_elapsed += dt * 1000.0
		if grow_elapsed >= grow_time:
			state = "mature"

func hit_test(px: float, py: float) -> bool:
	if dead:
		return false
	var s := depth_scale()
	var w := Config.GRASS_HITBOX_W * s
	# Growing tufts are clickable too; a floor keeps tiny sprouts hittable
	var h := maxf(height * growth_progress(), Config.GRASS_MIN_HITBOX_H) * s
	return px >= x - w / 2.0 and px <= x + w / 2.0 and py >= y - h - 4.0 and py <= y + 4.0

# Same rule as Flower.encourage_growth: each click takes a share of the time left
func encourage_growth() -> bool:
	if state != "growing":
		return false
	var boost := Config.CLICK_GROWTH_BOOST + Economy.level("growth_boost") * 0.08
	grow_elapsed += (grow_time - grow_elapsed) * boost
	shake_amount = 2.0
	if grow_elapsed >= grow_time:
		state = "mature"
	return true

func click() -> bool:
	if dead:
		return false
	if state == "growing":
		return encourage_growth()
	var tip_y := y - height * depth_scale()
	GameState.entities.pollen.push_back(Pollen.new(x, tip_y, "grass", true))
	dead = true
	return true

func render(pen: Pen) -> void:
	var s := depth_scale()
	var gp := growth_progress()
	if gp <= 0.0:
		return
	var h := height * gp * s
	var shake_x := 0.0
	if shake_amount > 0.0:
		shake_x = sin(shake_amount * 30.0) * shake_amount
	for blade in blades:
		var bx: float = x + blade.offsetX * s + shake_x
		var blade_h: float = h * blade.lengthMul
		var tip := Vector2(bx + sin(blade.angle) * blade_h, y - cos(blade.angle) * blade_h)
		var ctrl := Vector2(bx + sin(blade.angle) * blade_h * 0.3, y - blade_h * 0.55)
		pen.polyline(Pen.quad(Vector2(bx, y), ctrl, tip, 10), color, 1.5 * s, true)
