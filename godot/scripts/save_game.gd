# ═══════════════════════════════════════════════════════════════
# SAVE / LOAD — ported from js/save.js. Same JSON shape, version 6, written
# to a file in the user data folder instead of browser localStorage.
# Don't change the format without a migration.
# ═══════════════════════════════════════════════════════════════
class_name SaveGame

static func to_dict() -> Dictionary:
	var grounded: Array = []
	for p in GameState.entities.pollen:
		if not p.dead and (p.state == "grounded" or p.state == "falling"):
			grounded.push_back({ "x": p.x, "y": p.target_y if p.target_y else p.y })
	return {
		"pollenBank": GameState.pollen_bank,
		"totalPollenEarned": GameState.total_pollen_earned,
		"shopRevealed": GameState.shop_revealed,
		"upgrades": GameState.upgrades.duplicate(),
		"afidKills": GameState.afid_kills,
		"prestige": GameState.prestige,
		"pollen": grounded,
		"version": Config.SAVE_VERSION,
	}

static func write(path: String = Config.SAVE_PATH) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return # silent fail, like the JS
	f.store_string(JSON.stringify(to_dict()))

# Applies a parsed save. Returns false if the version isn't one we can read.
static func from_dict(data: Dictionary) -> bool:
	var version := int(data.get("version", 0))
	if version < 2 or version > 6:
		return false
	GameState.pollen_bank = float(data.get("pollenBank", 0))
	GameState.total_pollen_earned = float(data.get("totalPollenEarned", 0))
	GameState.shop_revealed = bool(data.get("shopRevealed", false))
	GameState.upgrades = {}
	var ups = data.get("upgrades", {})
	if ups is Dictionary:
		for k in ups:
			GameState.upgrades[k] = int(ups[k]) # JSON numbers load as floats
	GameState.afid_kills = int(data.get("afidKills", 0))
	GameState.prestige = int(data.get("prestige", 0))

	# Migrate v3/v4 saves: old beetleArrived flag → beetle upgrade
	if data.get("beetleArrived", false) and not GameState.upgrades.get("beetle", 0):
		GameState.upgrades["beetle"] = 1

	# v4+: restore grounded pollen
	var pollen = data.get("pollen", null)
	if pollen is Array:
		for p in pollen:
			var grain := Pollen.new(float(p.x), float(p.y), "restored")
			grain.state = "grounded"
			grain.target_y = float(p.y)
			GameState.entities.pollen.push_back(grain)
	return true

static func read(path: String = Config.SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var raw := FileAccess.get_file_as_string(path)
	var data = JSON.parse_string(raw)
	if not (data is Dictionary):
		return false
	return from_dict(data)

static func erase(path: String = Config.SAVE_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
