# ═══════════════════════════════════════════════════════════════
# HEADLESS TESTS — the JS tests in ../tests/*.test.js, ported, plus a check
# that every upgrade's cost and shop text match the JS game level by level.
# Run from the repo root:
#   godot --headless --path godot res://tests/test_runner.tscn
# Add `-- --keep-log` to keep the bot's playtest log for a look.
# Exits 0 when everything passes, 1 otherwise.
# ═══════════════════════════════════════════════════════════════
extends Node

var _passed := 0
var _failed: Array = []
var _current := ""

# A stand-in AFID for click-priority tests
class FakeAfid:
	var squished := false
	func hit_test(_x: float, _y: float) -> bool:
		return true

func _ready() -> void:
	GameLog.quiet = true
	_run_all()
	print("")
	if _failed.is_empty():
		print("All %d tests passed." % _passed)
	else:
		for f in _failed:
			print("FAILED: ", f)
		print("%d passed, %d failed." % [_passed, _failed.size()])
	get_tree().quit(0 if _failed.is_empty() else 1)

# ── helpers (mirror tests/helpers.js) ──────────────────────────
func reset_state(upgrades := {}) -> void:
	for k in GameState.entities.keys():
		GameState.entities[k] = []
	GameState.pollen_bank = 0.0
	GameState.total_pollen_earned = 0.0
	GameState.shop_revealed = true # skip the shop-reveal signal
	GameState.upgrades = upgrades.duplicate()
	GameState.prestige = 0
	Effects.list = []

func ground_pollen(x: float, y: float = Config.GROUND_Y + 20.0) -> Pollen:
	var p := Pollen.new(x, y, "test")
	p.state = "grounded"
	p.y = y
	p.target_y = y
	GameState.entities.pollen.push_back(p)
	return p

func approx(a: float, b: float, eps := 1e-9) -> bool:
	return absf(a - b) < eps

func check(ok: bool, what: String) -> void:
	if not ok:
		_failed.push_back("%s: %s" % [_current, what])
		_current_ok = false

func eq(got, want, what := "") -> void:
	check(got == want, "%s expected %s, got %s" % [what, str(want), str(got)])

var _current_ok := true

func run(name: String, fn: Callable) -> void:
	_current = name
	_current_ok = true
	fn.call()
	if _current_ok:
		_passed += 1
		print("  ok  ", name)
	else:
		print("  FAIL ", name)

func _run_all() -> void:
	print("economy")
	run("pollen rounds to nearest tenth, never down", t_round)
	run("bank never accumulates float drift", t_drift)
	run("affordability works at the decimal edge", t_afford)
	run("box display: whole numbers plain, decimals to one place", t_format)
	run("Homesick Heart: 4 levels costing 150 / 390 / 1015 / 2637", t_hh_costs)
	run("Homesick Heart text shows range and top bonus per level", t_hh_text)
	run("Homecoming Pride: costs 60 x1.8 and text matches the code", t_pride)
	run("every upgrade's cost and text match the JS game", t_upgrade_parity)
	print("grass")
	run("a fresh sprout is clickable", t_sprout_click)
	run("a click takes 15% of the time left", t_grass_click)
	run("10 clicks leave about 3.1s of 16s, with no pollen dropped early", t_grass_10)
	run("Green Thumb boosts grass too (+8% per level)", t_grass_thumb)
	run("mature grass still drops one pollen and is gone", t_grass_mature)
	print("input")
	run("petals win over the pollen behind them", t_petals_win)
	run("with no petals left, the click goes to the pollen", t_no_petals)
	run("an AFID on the flower is hit before the petals", t_afid_first)
	run("clicking drops a petal and leaves the pollen falling", t_click_petal)
	run("empty sky is a planting click; bare ground is nothing", t_sky)
	print("snail")
	run("starting range ends one band from the box (x 230)", t_start_range)
	run("each Homesick Heart level adds one band of range", t_range_levels)
	run("level 4 reaches the true edge, and old level-5 saves keep full range", t_range_edge)
	run("he spawns at his house beside the box", t_spawn_home)
	run("with nothing in range he walks home and waits there", t_walk_home)
	run("deposits pay pack x multiplier to one decimal", t_deposits)
	run("charge caps at the Homesick Heart level (top bonus x1.8)", t_charge_cap)
	run("turn-in crit shows gain and multiplier, sized by bands crossed", t_crit_text)
	run("a x1 deposit plays no crit", t_no_crit)
	run("crit grows with bands crossed", t_crit_grows)
	run("full trip: fetch in range, cross a band, deposit with bonus, go home", t_full_trip)
	print("save and play")
	run("a save round-trips bank, upgrades and grounded pollen", t_save_roundtrip)
	run("an old v3 save with the beetle flag loads with the beetle hired", t_save_v3)
	run("saves from an unknown version are refused", t_save_version)
	run("15 minutes of simple play runs without errors and earns pollen", t_play_smoke)
	print("playtest log")
	run("the log records clicks, planting, buys, deposits, AFIDs and snapshots", t_log_events)
	run("each line is on disk as soon as it's logged", t_log_flushed)
	run("snapshots come every 15 seconds and give pollen per minute", t_log_snapshots)
	run("with no session open nothing is written", t_log_closed)

# ── economy ────────────────────────────────────────────────────
func t_round() -> void:
	eq(Economy.round_pollen(3 * 1.4), 4.2)
	eq(Economy.round_pollen(0.1 + 0.2), 0.3)

func t_drift() -> void:
	reset_state()
	for i in 1000:
		Economy.add_pollen(0.1, "test")
	eq(GameState.pollen_bank, 100.0, "bank")
	eq(GameState.total_pollen_earned, 100.0, "total")

func t_afford() -> void:
	reset_state()
	GameState.pollen_bank = 149.8
	eq(Economy.spend_pollen(150, "test"), false)
	GameState.pollen_bank = 149.9
	Economy.add_pollen(0.1, "test")
	eq(Economy.spend_pollen(150, "test"), true)
	eq(GameState.pollen_bank, 0.0)

func t_format() -> void:
	eq(Economy.format_pollen(47), "47")
	eq(Economy.format_pollen(47.6), "47.6")
	eq(Economy.format_pollen(0.1 + 0.2), "0.3")

func t_hh_costs() -> void:
	var hh := Economy.find_upgrade("snail_range")
	eq(int(hh.maxLevel), 4, "maxLevel")
	var costs := []
	for lvl in 4:
		reset_state({ "snail": 1, "snail_range": lvl })
		costs.push_back(Economy.upgrade_cost(hh))
	eq(costs, [150, 390, 1015, 2637])

func t_hh_text() -> void:
	reset_state({ "snail": 1 })
	var hh := Economy.find_upgrade("snail_range")
	var texts := []
	for l in [1, 2, 3, 4]:
		texts.push_back(hh.effect.call(l))
	eq(texts, [
		"40% of the garden · up to ×1.2",
		"60% of the garden · up to ×1.4",
		"80% of the garden · up to ×1.6",
		"100% of the garden · up to ×1.8",
	])

func t_pride() -> void:
	var pr := Economy.find_upgrade("snail_charge_value")
	var costs := []
	for lvl in 4:
		reset_state({ "snail": 1, "snail_range": 1, "snail_charge_value": lvl })
		costs.push_back(Economy.upgrade_cost(pr))
	eq(costs, [60, 108, 195, 350])
	eq("%s — %s" % [pr.desc, pr.effect.call(1)], "+0.1× per band he crosses — each band +0.3× (was +0.2×)")
	reset_state({ "snail": 1, "snail_range": 1, "snail_charge_value": 1 })
	check(approx(Economy.snail_step_value(), 0.3), "step value")

# tests/upgrades_expected.json is written from the JS game by
# tools/dump_upgrades.mjs: for each upgrade, cost and shop line at levels 0..10.
func t_upgrade_parity() -> void:
	var f := FileAccess.open("res://tests/upgrades_expected.json", FileAccess.READ)
	check(f != null, "missing tests/upgrades_expected.json")
	if f == null:
		return
	var expected: Dictionary = JSON.parse_string(f.get_as_text())
	var ids := []
	for u in Economy.upgrades():
		ids.push_back(u.id)
	eq(ids, expected.order, "upgrade order")
	for u in Economy.upgrades():
		var want: Dictionary = expected.upgrades.get(u.id, {})
		check(not want.is_empty(), "%s not in the JS game" % u.id)
		if want.is_empty():
			continue
		eq(u.name, want.name, u.id + " name")
		eq(u.get("requires", ""), want.requires, u.id + " requires")
		eq(int(u.get("maxLevel", -1)), int(want.maxLevel), u.id + " maxLevel")
		for lvl in want.levels.size():
			var row: Dictionary = want.levels[lvl]
			# the snail's range text reads his range level, so set the same upgrades the dump used
			var ups := { "snail": 1 }
			ups[u.id] = lvl
			reset_state(ups)
			eq(Economy.upgrade_cost(u), int(row.cost), "%s cost at %d" % [u.id, lvl])
			eq(Economy.upgrade_desc_line(u), row.line, "%s text at %d" % [u.id, lvl])
	reset_state()
	for n in 5:
		GameState.prestige = n
		eq(Economy.prestige_cost(), int(expected.prestigeCosts[n]), "prestige cost %d" % n)

# ── grass ──────────────────────────────────────────────────────
func sprout(x := 400.0, upgrades := {}) -> Grass:
	reset_state(upgrades)
	var g := Grass.new(x, Config.GROUND_Y + 30.0)
	g.grow_time = 16000.0
	g.grow_elapsed = 0.0
	GameState.entities.grass.push_back(g)
	return g

func t_sprout_click() -> void:
	sprout()
	eq(ClickRules.pick(400, Config.GROUND_Y + 25.0).get("kind"), "grass")

func t_grass_click() -> void:
	var g := sprout()
	ClickRules.handle_click(400, Config.GROUND_Y + 25.0)
	check(approx(g.grow_elapsed, 2400), "grow_elapsed %s" % g.grow_elapsed)
	eq(g.dead, false)

func t_grass_10() -> void:
	var g := sprout()
	for i in 10:
		g.click()
	check(approx(g.grow_time - g.grow_elapsed, 16000 * pow(0.85, 10), 1e-6), "time left %s" % (g.grow_time - g.grow_elapsed))
	eq(g.state, "growing")
	eq(GameState.entities.pollen.size(), 0)

func t_grass_thumb() -> void:
	var g := sprout(400, { "growth_boost": 2 })
	g.click()
	check(approx(g.grow_elapsed, 16000 * 0.31, 1e-6), "grow_elapsed %s" % g.grow_elapsed)

func t_grass_mature() -> void:
	var g := sprout()
	g.grow_elapsed = g.grow_time
	g.update(0.016)
	eq(g.state, "mature")
	eq(g.click(), true)
	eq(g.dead, true)
	eq(GameState.entities.pollen.size(), 1)

# ── input ──────────────────────────────────────────────────────
func flower_with_pollen() -> Dictionary:
	reset_state()
	var f := Flower.new(500, Config.GROUND_Y + 30.0, 4)
	f.state = "mature"
	f.petals = 4
	GameState.entities.flowers.push_back(f)
	var p := Pollen.new(f.head_x() + 3, f.head_y() + 3, "test")
	p.state = "falling"
	GameState.entities.pollen.push_back(p)
	return { "f": f, "p": p, "x": f.head_x() + 3, "y": f.head_y() + 3 }

func t_petals_win() -> void:
	var d := flower_with_pollen()
	eq(ClickRules.pick(d.x, d.y).get("kind"), "petals")

func t_no_petals() -> void:
	var d := flower_with_pollen()
	d.f.petals = 0
	eq(ClickRules.pick(d.x, d.y).get("kind"), "pollen")

func t_afid_first() -> void:
	var d := flower_with_pollen()
	GameState.entities.afids.push_back(FakeAfid.new())
	eq(ClickRules.pick(d.x, d.y).get("kind"), "afid")

func t_click_petal() -> void:
	var d := flower_with_pollen()
	ClickRules.handle_click(d.x, d.y)
	eq(d.f.petals, 3)
	eq(d.p.state, "falling")

func t_sky() -> void:
	reset_state()
	eq(ClickRules.pick(900, 100).get("kind"), "sky")
	eq(ClickRules.pick(900, Config.GROUND_Y + 50.0), {})

# ── snail ──────────────────────────────────────────────────────
func snail_at(x: float = Snail.HOME_X) -> Snail:
	var s := Snail.new(x)
	GameState.entities.snails.push_back(s)
	return s

func target_for(level: int, xs: Array):
	reset_state({ "snail": 1, "snail_range": level })
	var s := snail_at()
	for x in xs:
		ground_pollen(x)
	s.find_pollen()
	return Util.js_round(s.target.x) if s.target else null

func deposit(level: int, pack: int, bands: int, pride := 0) -> Dictionary:
	reset_state({ "snail": 1, "snail_range": level, "snail_charge_value": pride })
	var s := snail_at()
	for i in pack:
		var p := ground_pollen(100)
		p.state = "carried"
		p.carried_by = s
	s.carrying = pack
	s.peak = bands * Snail.BAND + 1
	s.deposit()
	var fx := []
	for f in Effects.list:
		fx.push_back({ "text": f.text, "bands": f.bands })
	return { "bank": GameState.pollen_bank, "fx": fx }

func t_start_range() -> void:
	eq(Snail.BOX_CX + Snail.fetch_range_for(0), 230.0)
	eq(target_for(0, [220]), 220.0)
	eq(target_for(0, [240]), null)

func t_range_levels() -> void:
	eq(target_for(1, [400]), 400.0)
	eq(target_for(1, [410]), null)
	eq(target_for(3, [740]), 740.0)
	eq(target_for(3, [750]), null)

func t_range_edge() -> void:
	eq(Snail.fetch_range_for(4), INF)
	eq(target_for(4, [955]), 955.0)
	eq(target_for(5, [955]), 955.0)

func t_spawn_home() -> void:
	reset_state({ "snail": 1 })
	var s := snail_at()
	eq(s.x, Config.BOX_X + Config.BOX_W + Config.SNAIL_HOME_OFFSET)

func t_walk_home() -> void:
	reset_state({ "snail": 1, "snail_range": 0 })
	var s := snail_at(480)
	ground_pollen(600) # out of range at level 0
	for i in 600:
		s.update(1.0 / 30.0) # 20 simulated seconds
	check(absf(s.x - Snail.HOME_X) <= 3.0, "ended at x %s" % s.x)
	eq(s.state, "idle")

func t_deposits() -> void:
	eq(deposit(2, 3, 2).bank, 4.2) # x1.4
	eq(deposit(1, 1, 1).bank, 1.2) # x1.2
	eq(deposit(0, 3, 0).bank, 3.0) # x1

func t_charge_cap() -> void:
	var d := deposit(4, 3, 5)
	eq(d.bank, 5.4)
	eq(d.fx[0].text if d.fx.size() else "", "+2.4 ×1.8")

func t_crit_text() -> void:
	eq(deposit(2, 3, 2).fx, [{ "text": "+1.2 ×1.4", "bands": 2 }])
	eq(deposit(1, 1, 1).fx, [{ "text": "+0.2 ×1.2", "bands": 1 }])
	eq(deposit(4, 3, 3).fx, [{ "text": "+1.8 ×1.6", "bands": 3 }])

func t_no_crit() -> void:
	eq(deposit(0, 3, 0).fx, [])

func t_crit_grows() -> void:
	var sizes := []
	for b in [1, 2, 3, 4]:
		sizes.push_back(Effects.crit_scale(b))
	for i in range(1, sizes.size()):
		check(sizes[i].sparks > sizes[i - 1].sparks, "sparks")
		check(sizes[i].ring > sizes[i - 1].ring, "ring")
		check(sizes[i].font > sizes[i - 1].font, "font")

func t_full_trip() -> void:
	reset_state({ "snail": 1, "snail_range": 1, "snail_capacity": 2 }) # pack of 3
	var s := snail_at()
	for x in [300, 320, 340, 500]: # 500 is out of range at level 1
		ground_pollen(x)
	var seen := []
	var t := 0.0
	while t < 120.0:
		for p in GameState.entities.pollen:
			p.update(1.0 / 30.0)
		s.update(1.0 / 30.0)
		GameState.entities.pollen = GameState.entities.pollen.filter(func(p): return not p.dead)
		if not Effects.list.is_empty():
			for f in Effects.list:
				seen.push_back(f.text)
			Effects.list = []
		t += 1.0 / 30.0
	eq(GameState.pollen_bank, 3.6, "bank")
	eq(seen, ["+0.6 ×1.2"])
	var left := []
	for p in GameState.entities.pollen:
		left.push_back(Util.js_round(p.x))
	eq(left, [500.0])
	check(absf(s.x - Snail.HOME_X) <= 3.0, "ended at x %s" % s.x)

# ── save and play ──────────────────────────────────────────────
const TEST_SAVE := "user://test-save.json" # never the real save

func t_save_roundtrip() -> void:
	reset_state({ "garden_plots": 3, "snail": 1, "snail_range": 2 })
	GameState.pollen_bank = 47.6
	GameState.total_pollen_earned = 312.4
	GameState.afid_kills = 9
	GameState.prestige = 1
	ground_pollen(321)
	SaveGame.write(TEST_SAVE)
	reset_state()
	GameState.afid_kills = 0
	eq(SaveGame.read(TEST_SAVE), true, "read")
	SaveGame.erase(TEST_SAVE)
	eq(GameState.pollen_bank, 47.6, "bank")
	eq(GameState.total_pollen_earned, 312.4, "total")
	eq(GameState.upgrades, { "garden_plots": 3, "snail": 1, "snail_range": 2 }, "upgrades")
	eq(GameState.afid_kills, 9, "kills")
	eq(GameState.prestige, 1, "prestige")
	eq(GameState.entities.pollen.size(), 1, "pollen count")
	if GameState.entities.pollen.size():
		eq(GameState.entities.pollen[0].x, 321.0, "pollen x")
		eq(GameState.entities.pollen[0].state, "grounded", "pollen state")

func t_save_v3() -> void:
	reset_state()
	eq(SaveGame.from_dict({ "version": 3, "pollenBank": 12, "upgrades": { "snail": 1 }, "beetleArrived": true }), true)
	eq(GameState.upgrades, { "snail": 1, "beetle": 1 })

func t_save_version() -> void:
	reset_state()
	eq(SaveGame.from_dict({ "version": 7, "pollenBank": 999 }), false)
	eq(SaveGame.from_dict({ "version": 1, "pollenBank": 999 }), false)
	eq(GameState.pollen_bank, 0.0)

# A simple bot: every half second it squishes AFIDs, takes petals and pollen,
# clicks grass, plants in the sky, and buys the cheapest upgrade it can afford.
func t_play_smoke() -> void:
	var step := (load("res://scripts/main.gd") as GDScript)
	GameLog.start_session(TEST_LOG) # also measures how big a busy log gets
	reset_state()
	GameState.shop_revealed = false
	GameState.pollen_bank = Config.STARTING_POLLEN
	GameState.time = 0.0
	GameState.afid_spawn_timer = 0.0
	GameState.grass_spawn_timer = 0.0
	var dt := 1.0 / 30.0
	var t := 0.0
	var next_act := 0.0
	var bought := 0
	while t < 900.0:
		GameState.last_save = -1e12 # keep the real save untouched
		step.step(dt)
		t += dt
		if t >= next_act:
			next_act += 0.5
			for a in GameState.entities.afids:
				if not a.squished:
					ClickRules.handle_click(a.x, a.y)
			for f in GameState.entities.flowers:
				if f.state == "mature" and f.petals > 0:
					ClickRules.handle_click(f.head_x(), f.head_y())
			for p in GameState.entities.pollen:
				if p.state == "grounded":
					ClickRules.handle_click(p.x, p.y)
			for g in GameState.entities.grass:
				ClickRules.handle_click(g.x, g.y - 2)
			ClickRules.handle_click(randf_range(150, 900), randf_range(80, Config.GROUND_Y - 40))
			var best := {}
			for u in Economy.upgrades():
				if u.has("requires") and Economy.level(u.requires) <= 0:
					continue
				if u.has("maxLevel") and Economy.level(u.id) >= u.maxLevel:
					continue
				if best.is_empty() or Economy.upgrade_cost(u) < Economy.upgrade_cost(best):
					best = u
			if not best.is_empty() and Economy.buy(best):
				bought += 1
	check(GameState.total_pollen_earned > 100.0, "earned only %s" % GameState.total_pollen_earned)
	check(bought >= 5, "bought only %d upgrades" % bought)
	check(GameState.shop_revealed, "shop never revealed")
	print("      (bot earned %s pollen and bought %d upgrades)" % [Economy.format_pollen(GameState.total_pollen_earned), bought])
	GameLog.end_session("test")
	var bytes := FileAccess.get_file_as_bytes(TEST_LOG).size()
	var lines := read_log().size()
	if "--keep-log" in OS.get_cmdline_user_args(): # to look at a busy log by hand
		DirAccess.copy_absolute(ProjectSettings.globalize_path(TEST_LOG), ProjectSettings.globalize_path("user://bot-playtest.jsonl"))
		print("      (kept at %s)" % ProjectSettings.globalize_path("user://bot-playtest.jsonl"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_LOG))
	var per_hour := bytes * 4.0 / 1048576.0
	print("      (log: %d lines, %.2f MB per hour of play)" % [lines, per_hour])
	check(per_hour < 4.0, "log too big: %.2f MB/hour" % per_hour)
	check(lines > 100, "log has only %d lines" % lines)

# ── playtest log ───────────────────────────────────────────────
const TEST_LOG := "user://test-playtest.jsonl" # never the real logs folder

func read_log() -> Array:
	var out := []
	for line in FileAccess.get_file_as_string(TEST_LOG).split("\n", false):
		out.push_back(JSON.parse_string(line))
	return out

func events_named(rows: Array, ev: String) -> Array:
	return rows.filter(func(r): return r is Dictionary and r.get("ev") == ev)

func t_log_events() -> void:
	reset_state({ "snail": 1, "snail_range": 2 })
	GameState.pollen_bank = 100.0
	GameLog.start_session(TEST_LOG)
	ClickRules.handle_click(500, 100)                       # plants a seed
	ClickRules.handle_click(900, Config.GROUND_Y + 50.0)    # bare ground
	Economy.buy(Economy.find_upgrade("click_power"))
	var s := snail_at()
	var p := ground_pollen(100)
	p.state = "carried"
	p.carried_by = s
	s.carrying = 1
	s.peak = 2 * Snail.BAND + 1
	s.deposit()
	var afid := Afid.new()
	GameState.entities.afids.push_back(afid)
	var biter := Afid.new()
	var bitten := Flower.new(600, Config.GROUND_Y + 30.0, 4)
	bitten.state = "mature"
	GameState.entities.flowers.push_back(bitten)
	biter.target = bitten
	biter.state = "eating"
	biter.bite()
	afid.take_damage(99, "beetle")
	GameLog.end_session("test")
	var rows := read_log()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_LOG))
	for r in rows:
		check(r is Dictionary and r.has("t") and r.has("ev"), "bad line %s" % str(r))
	eq(rows[0].ev, "session_start", "first line")
	eq(rows[-1].ev, "session_end", "last line")
	var clicks := events_named(rows, "click")
	eq(clicks.map(func(c): return c.hit), ["sky", "none"], "click hits")
	eq(clicks[0].x if clicks.size() else -1, 500, "click x")
	var plants := events_named(rows, "plant")
	eq(plants.size(), 1, "plant lines")
	var buys := events_named(rows, "buy")
	eq(buys.size(), 1, "buy lines")
	if buys.size():
		eq([buys[0].id, int(buys[0].level), int(buys[0].cost)], ["click_power", 1, 25], "buy")
	var deps := events_named(rows, "deposit")
	eq(deps.size(), 1, "deposit lines")
	if deps.size():
		eq([int(deps[0].pack), deps[0].mult, int(deps[0].bands), deps[0].gain, deps[0].crit], [1, 1.4, 2, 1.4, true], "deposit")
	var bites := events_named(rows, "afid_bite")
	eq(bites.map(func(b): return [b.on, int(b.x)]), [["flower", 600]], "bites")
	var kills := events_named(rows, "afid_kill")
	eq(kills.map(func(k): return k.by), ["beetle"], "kills")
	check(events_named(rows, "pollen").size() >= 3, "pollen lines (plant, buy, deposit)")
	var snaps := events_named(rows, "snapshot")
	check(snaps.size() >= 2, "a snapshot at start and end")
	if snaps.size():
		var last: Dictionary = snaps[-1]
		for key in ["bank", "totalEarned", "pollenPerMin", "plants", "grass", "snails", "afids", "upgrades"]:
			check(last.has(key), "snapshot has " + key)
		check(last.plants.any(func(pl): return pl.kind == "seed"), "the planted seed is in the snapshot")
		eq(last.upgrades.get("click_power"), 1.0, "upgrade level")

func t_log_flushed() -> void:
	reset_state()
	GameLog.start_session(TEST_LOG)
	GameLog.event("marker", { "n": 7 })
	# read it back while the session is still open, as after a crash
	var rows := read_log()
	GameLog.end_session("test")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_LOG))
	eq(events_named(rows, "marker").size(), 1, "marker on disk")

func t_log_snapshots() -> void:
	reset_state()
	GameState.time = 0.0
	GameLog.start_session(TEST_LOG) # snapshot at 0
	for i in 60 * 30: # one minute at 30 fps, earning 1 pollen a second
		GameState.time += 1.0 / 30.0
		if i % 30 == 29:
			Economy.add_pollen(1, "test")
		GameLog.tick(1.0 / 30.0)
	var rows := read_log()
	GameLog.end_session("test")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_LOG))
	var snaps := events_named(rows, "snapshot")
	eq(snaps.size(), 5, "snapshots at 0, 15, 30, 45, 60 s")
	if snaps.size() == 5:
		eq(snaps[4].totalEarned, 60.0, "earned")
		check(absf(float(snaps[4].pollenPerMin) - 60.0) < 0.5, "per minute %s" % snaps[4].pollenPerMin)

func t_log_closed() -> void:
	reset_state()
	eq(GameLog.is_open(), false, "no session")
	var heard := []
	var listen := func(ev, _d): heard.push_back(ev)
	GameLog.logged.connect(listen)
	ClickRules.handle_click(900, Config.GROUND_Y + 50.0)
	GameLog.logged.disconnect(listen)
	eq(heard, ["click"], "signal still fires")
