# ═══════════════════════════════════════════════════════════════
# INPUT RULES — click priority stack. Ported from js/input.js.
# pick_click_target is a pure lookup, so clicks, the hover cursor and tests
# all share one order.
# ═══════════════════════════════════════════════════════════════
class_name ClickRules

static func is_clickable_pollen(p) -> bool:
	return p.state == "falling" or p.state == "grounded" or p.state == "emitting"

# What a click at (x, y) would hit, in priority order. Returns
# { kind, entity } or {} for empty ground.
#   1. AFIDs — first, so one sitting on a flower head can still be squished
#   2. Mature flower petals — above pollen (playtest 4)
#   3. Pollen (falling, grounded, emitting)
#   4. Growing and maturing flowers (encourage growth)
#   5. Grass tufts
#   6. Sky — plant a seed
static func pick(x: float, y: float) -> Dictionary:
	for afid in GameState.entities.afids:
		if not afid.squished and afid.hit_test(x, y):
			return { "kind": "afid", "entity": afid }
	for flower in GameState.entities.flowers:
		if flower.state == "mature" and flower.petals > 0 and flower.hit_test_head(x, y):
			return { "kind": "petals", "entity": flower }
	for p in GameState.entities.pollen:
		if is_clickable_pollen(p) and Util.point_in_circle(x, y, p.x, p.y, Config.POLLEN_RADIUS + 8.0):
			return { "kind": "pollen", "entity": p }
	for flower in GameState.entities.flowers:
		if (flower.state == "growing" or flower.state == "maturing") and (flower.hit_test_head(x, y) or flower.hit_test_stem(x, y)):
			return { "kind": flower.state, "entity": flower }
	for grass in GameState.entities.grass:
		if grass.hit_test(x, y):
			return { "kind": "grass", "entity": grass }
	if y < Config.GROUND_Y:
		return { "kind": "sky", "entity": null }
	return {}

static func handle_click(x: float, y: float) -> Dictionary:
	if GameState.run_over: # the garden has stopped
		return {}
	var hit := pick(x, y)
	GameLog.click(x, y, hit.get("kind", "none"))
	if hit.is_empty():
		return hit
	match hit.kind:
		"afid":
			hit.entity.take_damage(1 + Economy.level("click_power"), "click")
		"petals":
			hit.entity.drop_petal("clicked")
		"pollen":
			hit.entity.collect(Chain.box_target())
			Chain.fire(hit.entity) # arcs on to nearby pollen when charged
		"growing", "maturing":
			hit.entity.encourage_growth()
			hit.entity.shake_amount = 2.0
		"grass":
			hit.entity.click()
		"sky":
			var max_plots := Config.STARTING_PLOTS + Economy.level("garden_plots")
			var current: int = GameState.entities.seeds.size() + GameState.live_flower_count()
			if current < max_plots and Economy.spend_pollen(Config.SEED_COST, "plant-seed"):
				GameState.entities.seeds.push_back(Seed.new(x, y))
				GameLog.event("plant", { "x": int(round(x)), "y": int(round(y)), "plots": max_plots, "inUse": current + 1 })
	return hit
