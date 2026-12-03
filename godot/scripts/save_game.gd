# ═══════════════════════════════════════════════════════════════
# SAVE / LOAD — ported from js/save.js, written to a file in the user data
# folder instead of browser localStorage. Don't change the format without a
# migration.
#
# Version 7 (v1.2) adds the run (runTime, runOver) and blue pollen. A save
# from before 1.2 doesn't carry into a 1.2 run: its upgrades were bought at
# the old prices, it may have the snail or beetle, and its lifetime pollen
# would end the run at once. So it's copied aside, untouched, to
# garden-idle-save.pre-1.2.json and the game starts a fresh run.
# ═══════════════════════════════════════════════════════════════
class_name SaveGame

static func to_dict() -> Dictionary:
	var grounded: Array = []
	for p in GameState.entities.pollen:
		if not p.dead and (p.state == "grounded" or p.state == "falling"):
			grounded.push_back({ "x": p.x, "y": p.target_y if p.target_y else p.y, "blue": p.blue })
	return {
		"pollenBank": GameState.pollen_bank,
		"totalPollenEarned": GameState.total_pollen_earned,
		"shopRevealed": GameState.shop_revealed,
		"upgrades": GameState.upgrades.duplicate(),
		"afidKills": GameState.afid_kills,
		"prestige": GameState.prestige,
		"runTime": snappedf(GameState.run_time, 0.01),
		"runOver": GameState.run_over,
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
	if version != Config.SAVE_VERSION:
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
	GameState.run_time = float(data.get("runTime", 0))
	GameState.run_over = bool(data.get("runOver", false))

	# Restore grounded pollen
	var pollen = data.get("pollen", null)
	if pollen is Array:
		for p in pollen:
			var grain := Pollen.new(float(p.x), float(p.y), "restored")
			grain.blue = bool(p.get("blue", false))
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
	if int(data.get("version", 0)) < Config.SAVE_VERSION:
		_set_aside(path)
		return false
	return from_dict(data)

# Keeps a pre-1.2 save as it was, next to the new one, and never overwrites an earlier copy
static func backup_path(path: String) -> String:
	return path.get_basename() + ".pre-1.2.json"

static func _set_aside(path: String) -> void:
	var dest := backup_path(path)
	if not FileAccess.file_exists(dest):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(dest))

static func erase(path: String = Config.SAVE_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
