# ═══════════════════════════════════════════════════════════════
# GAME STATE — autoload "GameState". Ported from js/state.js.
# Everything on the field lives in plain lists of entity objects; the field
# node draws them all in one depth-sorted pass, like the JS renderer.
# ═══════════════════════════════════════════════════════════════
extends Node

signal shop_reveal

var entities := {}
var pollen_bank := Config.STARTING_POLLEN
var afid_kills := 0
var total_pollen_earned := 0.0
var shop_revealed := false
var upgrades := {}
var afid_spawn_timer := 0.0
var afid_spawn_interval := 0.0   # current interval in ms (for display)
var grass_spawn_timer := 0.0
var prestige := 0
var time := 0.0
var last_snapshot := 0.0
var last_save := 0.0
var pollen_box_wiggle := 0.0
var ambient_clouds: Array = []
var debug_mode := false

# Dirt texture (generated once, stable across frames)
var dirt_rocks: Array = []

func _init() -> void:
	reset_entities()
	dirt_rocks = make_dirt_rocks()

# Back to a fresh game (Ctrl+R reset). The dirt stays as it is.
func reset_all() -> void:
	reset_entities()
	pollen_bank = Config.STARTING_POLLEN
	afid_kills = 0
	total_pollen_earned = 0.0
	shop_revealed = false
	upgrades = {}
	afid_spawn_timer = 0.0
	afid_spawn_interval = 0.0
	grass_spawn_timer = 0.0
	prestige = 0
	time = 0.0
	last_snapshot = 0.0
	last_save = 0.0
	pollen_box_wiggle = 0.0
	ambient_clouds = []
	Effects.list = []

func reset_entities() -> void:
	entities = { "seeds": [], "flowers": [], "pollen": [], "afids": [], "snails": [],
		"debris": [], "beetles": [], "grass": [] }

static func make_dirt_rocks() -> Array:
	var rocks: Array = []
	var g_y := Config.CANVAS_H * Config.SKY_RATIO
	var g_h := Config.CANVAS_H * (1.0 - Config.SKY_RATIO)
	for i in 100:
		var x := randf() * Config.CANVAS_W
		var y := g_y + 4.0 + randf() * (g_h - 8.0)
		var r := 1.5 + randf() * 3.0
		var dark := randf() < 0.5
		var a := 0.08 + randf() * 0.12
		var color := Util.rgb(20, 15, 10, a) if dark else Util.rgb(60, 50, 40, a)
		# Irregular polygon vertices (5-8 points)
		var num_verts := 5 + int(floor(randf() * 4))
		var verts := PackedVector2Array()
		for v in num_verts:
			var angle := float(v) / num_verts * TAU
			var jitter := 0.5 + randf() * 0.7 # 50-120% of base radius
			verts.push_back(Vector2(x + cos(angle) * r * jitter, y + sin(angle) * r * jitter))
		rocks.push_back({ "color": color, "verts": verts })
	return rocks

func live_flower_count() -> int:
	var n := 0
	for f in entities.flowers:
		if f.state != "dying" and f.state != "dead":
			n += 1
	return n

func grounded_pollen_count() -> int:
	var n := 0
	for p in entities.pollen:
		if p.state == "grounded":
			n += 1
	return n
