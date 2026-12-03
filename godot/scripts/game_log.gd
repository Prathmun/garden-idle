# ═══════════════════════════════════════════════════════════════
# PLAYTEST LOG — autoload "GameLog".
# Each play session writes one file to user://playtests/, one JSON object per
# line, so a tester can attach it to an email. Every line has "t" (seconds
# since the session started) and "ev" (what happened). Lines are flushed as
# they're written, so a crash or a closed window loses nothing.
#
#   session_start / session_end   bookends, with the wall-clock time
#   click     where, and what it hit (afid, petals, pollen, growing, maturing,
#             grass, sky, none)
#   plant     a seed planted from the sky
#   buy       upgrade, new level, cost
#   prestige  new prestige level
#   chain     chain lightning fired: where, and how many grains it picked
#   run_end   the run reached the goal: run time, pollen earned, bank, upgrades
#   deposit   snail turn-in: pack, multiplier, bands crossed, gain, crit shown
#   afid_spawn / afid_bite / afid_kill
#   pollen    every earn and spend (the economy log ported from js/logging.js)
#   snapshot  every 15 s: pollen, pollen per minute, run time, every plant
#             (with its blue petals), blue pollen, chain charge, the snail,
#             AFIDs, grass, beetles, upgrade levels
#
# With no session open (the tests, the screenshot tool) events only go to
# the `logged` signal.
# ═══════════════════════════════════════════════════════════════
extends Node

signal logged(ev: String, data: Dictionary)

const LOG_DIR := "user://playtests" # Godot keeps its own engine logs in user://logs
const MAX_BYTES := 50 * 1024 * 1024 # safety stop; a normal hour is 1-3 MB

var quiet := false          # tests turn console printing off
var path := ""              # file of the open session, "" when none
var _file: FileAccess = null
var _start_ms := 0
var _since_snapshot := 0.0
var _earned_samples: Array = [] # [t, total earned] at recent snapshots, for pollen/min

# ── session ────────────────────────────────────────────────────
# Opens a new log file. Called once by main when the game starts.
func start_session(file_path: String = "") -> void:
	end_session("restarted")
	if file_path == "":
		DirAccess.make_dir_recursive_absolute(LOG_DIR)
		var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
		file_path = "%s/playtest_%s.jsonl" % [LOG_DIR, stamp]
	_file = FileAccess.open(file_path, FileAccess.WRITE)
	if _file == null:
		push_warning("Playtest log: couldn't open %s" % file_path)
		path = ""
		return
	path = file_path
	_start_ms = Time.get_ticks_msec()
	_since_snapshot = 0.0
	_earned_samples = []
	event("session_start", {
		"at": Time.get_datetime_string_from_system(),
		"game": ProjectSettings.get_setting("application/config/version", ""),
		"os": OS.get_name(),
		"saveVersion": Config.SAVE_VERSION,
		"bank": GameState.pollen_bank,
		"totalEarned": GameState.total_pollen_earned,
		"runTime": snappedf(GameState.run_time, 0.1),
		"runOver": GameState.run_over,
		"prestige": GameState.prestige,
		"upgrades": GameState.upgrades.duplicate(),
	})
	snapshot()

func end_session(reason: String = "closed", with_snapshot: bool = true) -> void:
	if _file == null:
		return
	if with_snapshot:
		snapshot()
	event("session_end", { "at": Time.get_datetime_string_from_system(), "reason": reason })
	_file.close()
	_file = null

func is_open() -> bool:
	return _file != null

# Fallback if the game quits some other way than closing the window. The
# game state may already be gone here, so no final snapshot.
func _exit_tree() -> void:
	end_session("quit", false)

# Called every frame by main. Takes the snapshot on its interval.
func tick(dt: float) -> void:
	if _file == null:
		return
	_since_snapshot += dt * 1000.0
	if _since_snapshot >= Config.LOG_SNAPSHOT_INTERVAL:
		_since_snapshot -= Config.LOG_SNAPSHOT_INTERVAL
		snapshot()

func elapsed() -> float:
	return (Time.get_ticks_msec() - _start_ms) / 1000.0

# ── events ─────────────────────────────────────────────────────
func event(ev: String, data: Dictionary = {}) -> void:
	logged.emit(ev, data)
	if _file == null:
		return
	var line := { "t": snappedf(elapsed(), 0.01), "ev": ev }
	line.merge(data)
	var text := JSON.stringify(line, "", false) # keep "t" and "ev" first
	if _file.get_length() + text.length() > MAX_BYTES:
		if not _file.get_length() > MAX_BYTES:
			_file.store_line(JSON.stringify({ "t": line.t, "ev": "log_full" }, "", false))
			_file.flush()
		return
	_file.store_line(text)
	_file.flush()
	if not quiet and OS.has_feature("editor"):
		print(text)

func economy(type: String, amount: float, source: String) -> void:
	event("pollen", { "type": type, "amount": amount, "src": source, "bank": GameState.pollen_bank })

func click(x: float, y: float, hit: String) -> void:
	event("click", { "x": int(round(x)), "y": int(round(y)), "hit": hit })

func snapshot() -> void:
	if _file == null:
		return
	var t := GameState.time # game time, so a rate stays right in tests and fast runs
	var total := GameState.total_pollen_earned
	# pollen per minute over the last minute (or since the session started)
	_earned_samples.push_back([t, total])
	while _earned_samples.size() > 1 and t - float(_earned_samples[1][0]) >= 60.0 - 0.001:
		_earned_samples.pop_front()
	var first: Array = _earned_samples[0]
	var span := t - float(first[0])
	var per_min := (total - float(first[1])) / span * 60.0 if span > 0.5 else 0.0

	var plants: Array = []
	for f in GameState.entities.flowers:
		plants.push_back({ "kind": "flower", "x": int(round(f.x)), "y": int(round(f.y)), "stage": f.state,
			"grow": snappedf(f.growth_display(), 0.01), "petals": f.petals, "blue": f.blue_petal_count(),
			"health": snappedf(f.health, 0.01) })
	for s in GameState.entities.seeds:
		plants.push_back({ "kind": "seed", "x": int(round(s.x)), "y": int(round(s.y)), "stage": s.state })
	var grass: Array = []
	for g in GameState.entities.grass:
		grass.push_back({ "x": int(round(g.x)), "y": int(round(g.y)), "stage": g.state, "grow": snappedf(g.growth_progress(), 0.01) })
	var afids: Array = []
	for a in GameState.entities.afids:
		afids.push_back({ "x": int(round(a.x)), "y": int(round(a.y)), "hp": a.hp, "state": "squished" if a.squished else a.state })
	var snails: Array = []
	for s in GameState.entities.snails:
		snails.push_back({ "x": int(round(s.x)), "y": int(round(s.y)), "state": s.state, "pack": s.carrying,
			"cap": s.capacity, "bands": s.charge_steps() })
	var beetles: Array = []
	for b in GameState.entities.beetles:
		beetles.push_back({ "x": int(round(b.x)), "state": b.state })
	var grounded := 0
	var falling := 0
	var blue := 0
	for p in GameState.entities.pollen:
		if p.blue and not p.dead:
			blue += 1
		if p.state == "grounded":
			grounded += 1
		elif p.state == "falling":
			falling += 1
	event("snapshot", {
		"gameTime": snappedf(GameState.time, 0.1),
		"bank": GameState.pollen_bank,
		"totalEarned": total,
		"runTime": snappedf(GameState.run_time, 0.1),
		"pollenPerMin": snappedf(per_min, 0.1),
		"groundPollen": grounded,
		"fallingPollen": falling,
		"bluePollen": blue,
		"chainReady": GameState.chain_ready(),
		"plants": plants,
		"grass": grass,
		"snails": snails,
		"afids": afids,
		"beetles": beetles,
		"afidKills": GameState.afid_kills,
		"prestige": GameState.prestige,
		"upgrades": GameState.upgrades.duplicate(),
	})
