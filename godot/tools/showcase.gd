# ═══════════════════════════════════════════════════════════════
# SHOWCASE — draws the fixed scene in showcase.json and saves a screenshot,
# for side-by-side comparison with the JS game (see tools/js_showcase.mjs).
#   godot --path godot res://tools/showcase.tscn -- --shot=out.png [--shop]
# Needs a display (or xvfb-run); it doesn't work with --headless.
# ═══════════════════════════════════════════════════════════════
extends Node

var shot_path := "showcase.png"
var with_shop := false
var frames := 0

static func snake(key: String) -> String:
	var out := ""
	for ch in key:
		if ch != ch.to_lower():
			out += "_" + ch.to_lower()
		else:
			out += ch
	return out

static func apply(obj: Object, props: Dictionary) -> void:
	for key in props:
		var v = props[key]
		var prop := snake(key)
		if key == "ball":
			obj.ball = Vector2(v.x, v.y)
		elif key == "color" and v is String:
			var nums: PackedStringArray = v.replace("hsl(", "").replace(")", "").replace("%", "").split(",")
			obj.color = Util.hsl(float(nums[0]), float(nums[1]), float(nums[2]))
		elif typeof(obj.get(prop)) == TYPE_INT:
			obj.set(prop, int(v))
		else:
			obj.set(prop, v)

static func load_scene(path: String) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	GameState.reset_all()
	var s: Dictionary = data.state
	GameState.pollen_bank = s.pollenBank
	GameState.total_pollen_earned = s.totalPollenEarned
	GameState.shop_revealed = s.shopRevealed
	GameState.afid_kills = int(s.afidKills)
	GameState.prestige = int(s.prestige)
	for k in s.upgrades:
		GameState.upgrades[k] = int(s.upgrades[k])
	GameState.afid_spawn_timer = s.afidSpawnTimer
	GameState.afid_spawn_interval = s.afidSpawnInterval
	GameState.pollen_box_wiggle = s.pollenBoxWiggle
	GameState.time = data.time

	GameState.dirt_rocks = []
	for r in data.rocks:
		var verts := PackedVector2Array()
		for v in r.verts:
			verts.push_back(Vector2(r.x + v[0], r.y + v[1]))
		GameState.dirt_rocks.push_back({ "color": Util.rgb(r.color[0], r.color[1], r.color[2], r.color[3]), "verts": verts })

	for c in data.clouds:
		var cloud := Cloud.new()
		apply(cloud, c)
		GameState.ambient_clouds.push_back(cloud)
	for f in data.flowers:
		var fl := Flower.new(f.x, f.y, int(f.petals))
		apply(fl, f)
		GameState.entities.flowers.push_back(fl)
	for g in data.grass:
		var gr := Grass.new(g.x, g.y)
		apply(gr, g)
		GameState.entities.grass.push_back(gr)
	for p in data.pollen:
		var po := Pollen.new(p.x, p.y, "showcase")
		apply(po, p)
		GameState.entities.pollen.push_back(po)
	for sd in data.seeds:
		var se := Seed.new(sd.x, sd.y)
		apply(se, sd)
		GameState.entities.seeds.push_back(se)
	for sn in data.snails:
		var sl := Snail.new(sn.x)
		apply(sl, sn)
		GameState.entities.snails.push_back(sl)
	for a in data.afids:
		var af := Afid.new()
		apply(af, a)
		GameState.entities.afids.push_back(af)
	for b in data.beetles:
		var be := DungBeetle.new(b.x)
		apply(be, b)
		GameState.entities.beetles.push_back(be)
	for fx in data.effects:
		var e: Dictionary = fx.duplicate(true)
		var sparks: Array = []
		for sp in e.sparkList:
			sparks.push_back({ "vx": sp.vx, "vy": sp.vy, "color": Color(sp.color) })
		e.sparkList = sparks
		e.bands = int(e.bands)
		e.sparks = int(e.sparks)
		e.font = int(e.font)
		Effects.list.push_back(e)

func _ready() -> void:
	var src := "res://tools/showcase.json"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			shot_path = arg.substr(7)
		elif arg.begins_with("--scene="):
			src = arg.substr(8)
		elif arg == "--shop":
			with_shop = true
	load_scene(src)
	var field := Node2D.new()
	field.set_script(load("res://scripts/field.gd"))
	field.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(field)
	if with_shop:
		var ui := CanvasLayer.new()
		add_child(ui)
		var shop := Control.new()
		shop.set_script(load("res://scripts/shop.gd"))
		ui.add_child(shop)
		shop.open_shop()
		shop.sidebar.position.x = Config.CANVAS_W - shop.SIDEBAR_W
		shop._anim_t = shop._anim_dur
		shop.hide_timer = -1.0

func _process(_delta: float) -> void:
	frames += 1
	if frames == 6:
		var img := get_viewport().get_texture().get_image()
		img.save_png(shot_path)
		print("saved ", shot_path)
		get_tree().quit()
