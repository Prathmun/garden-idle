# ═══════════════════════════════════════════════════════════════
# ECONOMY — pollen bank, upgrades, prestige. Ported from js/economy.js.
# Pollen is kept to one decimal: always go through add_pollen/spend_pollen,
# and use format_pollen for display.
# ═══════════════════════════════════════════════════════════════
class_name Economy

# ── upgrade helpers ────────────────────────────────────────────
static func level(id: String) -> int:
	return int(GameState.upgrades.get(id, 0))

static func get_effective(base: float, upgrade_id: String, per_level: float) -> float:
	return base + level(upgrade_id) * per_level

# Snail charge payout per band crossed
static func snail_step_value() -> float:
	return get_effective(Config.SNAIL_STEP_VALUE, "snail_charge_value", Config.SNAIL_STEP_VALUE_PER_LEVEL)

# ── pollen ─────────────────────────────────────────────────────
# Round to nearest tenth on every change so float drift never builds up —
# never floor, since 3 × 1.4 can come out as 4.1999999.
static func round_pollen(n: float) -> float:
	return Util.js_round(n * 10.0) / 10.0

# Box display: "47" for whole numbers, "47.6" otherwise
static func format_pollen(n: float) -> String:
	var r := round_pollen(n)
	if r == floor(r):
		return str(int(r))
	return Util.fixed1(r)

static func add_pollen(amount: float, source: String) -> void:
	amount = round_pollen(amount)
	GameState.pollen_bank = round_pollen(GameState.pollen_bank + amount)
	GameState.total_pollen_earned = round_pollen(GameState.total_pollen_earned + amount)
	GameLog.economy("earned", amount, source)
	_check_shop_reveal()

static func spend_pollen(amount: float, dest: String) -> bool:
	if GameState.pollen_bank < amount:
		return false
	GameState.pollen_bank = round_pollen(GameState.pollen_bank - amount)
	GameLog.economy("spent", amount, dest)
	return true

static func _check_shop_reveal() -> void:
	if not GameState.shop_revealed and GameState.total_pollen_earned >= Config.SHOP_THRESHOLD:
		GameState.shop_revealed = true
		GameState.shop_reveal.emit()

# ── upgrade definitions ────────────────────────────────────────
static var _upgrades: Array = []

static func upgrades() -> Array:
	if _upgrades.is_empty():
		_upgrades = _define_upgrades()
	return _upgrades

static func find_upgrade(id: String) -> Dictionary:
	for u in upgrades():
		if u.id == id:
			return u
	return {}

static func _step_text(l: int) -> String:
	return Util.fixed1(Config.SNAIL_STEP_VALUE + l * Config.SNAIL_STEP_VALUE_PER_LEVEL)

static func _define_upgrades() -> Array:
	return [
		{
			"id": "garden_plots", "name": "Garden Plots",
			"desc": "+1 max plants/seeds at once",
			"baseCost": Config.PLOT_UPGRADE_COST,
			"linearCost": true, # linear scaling instead of exponential
			"effect": func(lvl: int) -> String: return "%d plots" % (Config.STARTING_PLOTS + lvl),
		},
		{
			"id": "petal_count", "name": "Petal Count",
			"desc": "+1 starting petal per flower (AFIDs grow stronger)",
			"baseCost": 15,
			"effect": func(lvl: int) -> String: return "%d–%d petals" % [1 + mini(lvl, 3) + Config.STARTING_PETALS[0], 3 + mini(lvl, 3) + Config.STARTING_PETALS[0]],
		},
		{
			"id": "click_power", "name": "Click Power",
			"desc": "+1 damage per click on AFIDs",
			"baseCost": 25,
			"effect": func(lvl: int) -> String: return "%d dmg" % (1 + lvl),
		},
		{
			"id": "growth_boost", "name": "Green Thumb",
			"desc": "Bigger growth boost on click",
			"baseCost": 10,
			"effect": func(lvl: int) -> String: return "%d%% boost" % int(Util.js_round((Config.CLICK_GROWTH_BOOST + lvl * 0.08) * 100.0)),
		},
		{
			"id": "growth_speed", "name": "Growth Speed",
			"desc": "Flowers grow faster",
			"baseCost": 20,
			"effect": func(lvl: int) -> String: return "%d%% speed" % int(Util.js_round((1.0 + lvl * 0.2) * 100.0)),
		},
		{
			"id": "spacing", "name": "Elbow Room",
			"desc": "Crowded plants suffer less",
			"baseCost": 30, "maxLevel": 5, "requires": "garden_plots",
			"effect": func(lvl: int) -> String: return "−%d%% crowding" % int(Util.js_round(lvl * Config.SPACING_UPGRADE_PER_LEVEL * 100.0)),
		},
		{
			"id": "snail", "name": "Hire Snail",
			"desc": "Auto-collects pollen from the ground",
			"baseCost": 20, "maxLevel": 1,
			"effect": func(lvl: int) -> String: return "Hired!" if lvl > 0 else "Collect pollen automatically",
			"onBuy": func() -> void: GameState.entities.snails.push_back(Snail.new(Snail.HOME_X)),
		},
		{
			"id": "snail_speed", "name": "Snail Speed",
			"desc": "Snail moves faster",
			"baseCost": 30, "requires": "snail",
			"effect": func(lvl: int) -> String: return "%d%% speed" % int(Util.js_round((1.0 + lvl * 0.3) * 100.0)),
		},
		{
			"id": "snail_capacity", "name": "Snail Pouch",
			"desc": "+1 pollen per snail trip",
			"baseCost": 40, "requires": "snail",
			"effect": func(lvl: int) -> String: return "carries %d" % (Config.SNAIL_CAPACITY + lvl),
		},
		{
			# Range: finite, one band of fetch range per level (he starts with SNAIL_START_BANDS).
			# The charge caps at the level, so the bonus grows with it. Starts well above pack
			# cost and scales faster — pack limits charge early, range limits it late.
			"id": "snail_range", "name": "Homesick Heart",
			"desc": "He fetches one band farther, and pollen is worth more the farther he strays",
			"flavor": "He's never liked leaving home. Every inch past the flowerbeds weighs a little heavier on his shell, and he frets the whole way out. But oh, the way back. The farther he strays from the box, the more he misses it, and the prouder he is of every grain he carries home. The Ladybug Court calls it devotion. He calls it being very, very brave.",
			"baseCost": 150, "costScale": 2.6, "maxLevel": Config.SNAIL_RANGE_LEVELS, "requires": "snail",
			"effect": func(lvl: int) -> String: return "%d%% of the garden · up to ×%s" % [
				int(Util.js_round(float(mini(Config.SNAIL_BANDS, Config.SNAIL_START_BANDS + lvl)) / Config.SNAIL_BANDS * 100.0)),
				Util.fixed1(1.0 + lvl * snail_step_value())],
		},
		{
			# Charge value: indefinite, exponential cost. Each level adds SNAIL_STEP_VALUE_PER_LEVEL
			# to what every band crossed adds to the multiplier.
			"id": "snail_charge_value", "name": "Homecoming Pride",
			"desc": "+%s× per band he crosses" % str(Config.SNAIL_STEP_VALUE_PER_LEVEL),
			"baseCost": 60, "requires": "snail_range",
			"effect": func(lvl: int) -> String: return "each band +%s× (was +%s×)" % [_step_text(lvl), _step_text(lvl - 1)],
		},
		{
			"id": "beetle", "name": "Hire Beetle",
			"desc": "A dung beetle that hunts AFIDs",
			"baseCost": 35, "maxLevel": 1,
			"effect": func(lvl: int) -> String: return "Hired!" if lvl > 0 else "Auto-damages AFIDs",
			"onBuy": func() -> void: _hire_beetle(),
		},
		{
			"id": "beetle_damage", "name": "Beetle Damage",
			"desc": "+1 beetle damage per hit",
			"baseCost": 20, "logCost": true, "requires": "beetle",
			"effect": func(lvl: int) -> String: return "%d dmg" % (Config.BEETLE_BALL_DAMAGE + lvl),
		},
		{
			"id": "beetle_speed", "name": "Beetle Speed",
			"desc": "Beetle moves faster",
			"baseCost": 20, "logCost": true, "requires": "beetle",
			"effect": func(lvl: int) -> String: return "+%d speed" % (lvl * 8),
		},
	]

static func _hire_beetle() -> void:
	var from_right := randf() > 0.5
	var start_x := Config.CANVAS_W + 30.0 if from_right else -30.0
	GameState.entities.beetles.push_back(DungBeetle.new(start_x))

static func upgrade_cost(upg: Dictionary) -> int:
	var lvl := level(upg.id)
	var base := float(upg.baseCost)
	if upg.get("linearCost", false):
		return int(base * (lvl + 1))
	if upg.get("logCost", false):
		return int(ceil(base * Util.log2(lvl + 2)))
	if upg.has("costScale"):
		return int(ceil(base * pow(upg.costScale, lvl)))
	return int(ceil(base * pow(Config.UPGRADE_COST_SCALE, lvl)))

# Shop line: "+1 max plants/seeds at once — 3 plots"
static func upgrade_desc_line(upg: Dictionary) -> String:
	return "%s — %s" % [upg.desc, upg.effect.call(level(upg.id) + 1)]

# Buys one level if affordable. Returns true on purchase.
static func buy(upg: Dictionary) -> bool:
	var lvl := level(upg.id)
	if upg.has("maxLevel") and lvl >= upg.maxLevel:
		return false
	var cost := upgrade_cost(upg)
	if not spend_pollen(cost, upg.id):
		return false
	GameState.upgrades[upg.id] = lvl + 1
	GameLog.event("buy", { "id": upg.id, "level": lvl + 1, "cost": cost, "bank": GameState.pollen_bank })
	if upg.has("onBuy"):
		upg.onBuy.call()
	return true

# ═══════════════════════════════════════════════════════════════
# PRESTIGE
# Cost: PRESTIGE_COST_BASE * (n+1)^2 where n = current prestige count.
# Effect: wipe garden + upgrades + pollen; increment prestige counter.
# First prestige unlocks seed-drop-on-flower-death and shifts flower
# centers blue. total_pollen_earned and afid_kills persist as lifetime stats.
# ═══════════════════════════════════════════════════════════════
static func prestige_cost() -> int:
	var n := GameState.prestige
	return Config.PRESTIGE_COST_BASE * (n + 1) * (n + 1)

static func is_prestige_visible() -> bool:
	var plot_count := level("garden_plots") + Config.STARTING_PLOTS
	return plot_count >= Config.PRESTIGE_PLOT_GATE

static func seed_drop_chance() -> float:
	# Pre-first-prestige: flowers do not drop seeds.
	# Post: base 5% + 2% per additional prestige level.
	if GameState.prestige <= 0:
		return 0.0
	return Config.SEED_DROP_CHANCE + (GameState.prestige - 1) * 0.02

static func do_prestige() -> void:
	GameState.prestige += 1
	GameState.pollen_bank = Config.STARTING_POLLEN
	GameState.upgrades = {}
	GameState.shop_revealed = false
	GameState.afid_spawn_timer = 0.0
	GameState.afid_spawn_interval = 0.0
	# Prime the grass spawner so the next tick gives the player something to click
	# instead of the full 18s wait.
	GameState.grass_spawn_timer = Config.GRASS_SPAWN_INTERVAL
	GameState.reset_entities()
	GameLog.economy("prestige", GameState.prestige, "ascend")
	GameLog.event("prestige", { "level": GameState.prestige })
