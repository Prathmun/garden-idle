# ═══════════════════════════════════════════════════════════════
# SPAWNERS — AFIDs, grass, ambient clouds. Ported from js/spawner.js.
# ═══════════════════════════════════════════════════════════════
class_name Spawner

# ── AFID spawner ───────────────────────────────────────────────
static func afid_spawn_interval() -> float:
	var plot_level := Config.STARTING_PLOTS + Economy.level("garden_plots")
	if plot_level < 5: return 0.0
	if plot_level < 10: return 60000.0
	if plot_level < 15: return 30000.0
	if plot_level < 30: return 20000.0
	return 12000.0

static func update_afid_spawner(dt: float) -> void:
	var interval := afid_spawn_interval()
	if interval == 0.0 or not GameState.shop_revealed:
		GameState.afid_spawn_timer = 0.0
		GameState.afid_spawn_interval = 0.0
		return
	if GameState.live_flower_count() == 0 and GameState.grounded_pollen_count() == 0:
		GameState.afid_spawn_timer = 0.0
		GameState.afid_spawn_interval = 0.0
		return
	GameState.afid_spawn_interval = interval
	GameState.afid_spawn_timer += dt * 1000.0
	if GameState.afid_spawn_timer >= interval:
		GameState.afid_spawn_timer -= interval
		var afid := Afid.new()
		GameState.entities.afids.push_back(afid)
		GameLog.event("afid_spawn", { "x": int(round(afid.x)), "y": int(round(afid.y)), "hp": afid.hp, "interval": int(interval) })

# ── grass spawner — rejection sampling, min-radius exclusion ───
static func try_spawn_grass() -> bool:
	var min_r := Config.GRASS_MIN_RADIUS
	var x_min := Config.GRASS_X_MARGIN_LEFT
	var x_max := Config.CANVAS_W - Config.GRASS_X_MARGIN_RIGHT
	var y_min := Config.GROUND_Y + Config.GROUND_H * 0.15
	var y_max := Config.GROUND_Y + Config.GROUND_H * 0.85
	for i in Config.GRASS_SPAWN_RETRIES:
		var x := Util.rand(x_min, x_max)
		var y := Util.rand(y_min, y_max)
		var ok := true
		for g in GameState.entities.grass:
			if Util.dist(x, y, g.x, g.y) < min_r:
				ok = false
				break
		if ok:
			GameState.entities.grass.push_back(Grass.new(x, y))
			return true
	return false

static func update_grass_spawner(dt: float) -> void:
	GameState.grass_spawn_timer += dt * 1000.0
	if GameState.grass_spawn_timer >= Config.GRASS_SPAWN_INTERVAL:
		GameState.grass_spawn_timer -= Config.GRASS_SPAWN_INTERVAL
		try_spawn_grass()

# ── ambient / idle ─────────────────────────────────────────────
static func update_ambient(dt: float) -> void:
	var is_idle: bool = GameState.entities.flowers.is_empty() and \
		GameState.entities.seeds.is_empty() and GameState.entities.afids.is_empty()
	if is_idle or randf() < 0.001:
		if GameState.ambient_clouds.size() < 3 and randf() < dt * (0.3 if is_idle else 0.05):
			GameState.ambient_clouds.push_back(Cloud.new())
	GameState.ambient_clouds = GameState.ambient_clouds.filter(func(c): return c.update(dt))
