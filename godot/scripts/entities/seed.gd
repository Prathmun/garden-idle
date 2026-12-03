# ═══════════════════════════════════════════════════════════════
# ENTITY: SEED — ported from js/entities/Seed.js
# ═══════════════════════════════════════════════════════════════
class_name Seed
extends RefCounted

const SKID_TIME := 0.3 # seconds to slide to a nudged spot

var type := "seed"
var x: float
var y: float
var target_y := Config.GROUND_Y + Util.rand(
	Config.GROUND_H * Config.FLOWER_DEPTH_RANGE[0],
	Config.GROUND_H * Config.FLOWER_DEPTH_RANGE[1])
var speed := Config.SEED_FALL_SPEED
var wobble := 0.0
var state := "falling" # falling → (skid) → sprouts
var dead := false
var from_x := 0.0
var to_x := 0.0
var skid_t := 0.0

func _init(px: float, start_y: float) -> void:
	x = px
	y = start_y

func update(dt: float) -> void:
	if state == "skid":
		skid_t += dt / SKID_TIME
		var k := clampf(skid_t, 0.0, 1.0)
		x = from_x + (to_x - from_x) * k * (2.0 - k) # ease-out slide
		if skid_t >= 1.0:
			sprout()
		return
	wobble += dt * 5.0
	x += sin(wobble) * 0.5
	y += speed * dt
	if y >= target_y:
		y = target_y
		land()

# Too close to another plant? Skid sideways to the nearest clear spot first.
func land() -> void:
	var nx := Spacing.resolve_nudge(x, y)
	if absf(nx - x) > 0.5:
		state = "skid"
		from_x = x
		to_x = nx
		skid_t = 0.0
	else:
		sprout()

func sprout() -> void:
	dead = true
	var petals := Util.rand_int(
		Config.STARTING_PETALS[0] + Economy.level("petal_count"),
		Config.STARTING_PETALS[1] + Economy.level("petal_count"))
	GameState.entities.flowers.push_back(Flower.new(x, y, petals))

func render(pen: Pen) -> void:
	pen.save()
	pen.translate(x, y)
	pen.rotate(sin(wobble) * 0.3)
	# Seed shape: small teardrop
	pen.fill_ellipse(0, 0, Config.SEED_RADIUS * 0.6, Config.SEED_RADIUS, Color("#8B6914"))
	pen.stroke_ellipse(0, 0, Config.SEED_RADIUS * 0.6, Config.SEED_RADIUS, Color("#6B4F10"), 0.5)
	pen.restore()
