# ═══════════════════════════════════════════════════════════════
# LOGGING — autoload "GameLog". Ported from js/logging.js.
# Every economy event and snapshot goes through here and is emitted as a
# signal, so writing playtest logs to a file later is a change in one place.
# For now it prints, like the JS version's console log.
# ═══════════════════════════════════════════════════════════════
extends Node

signal logged(kind: String, data: Dictionary)

var quiet := false # tests turn printing off

func snapshot() -> void:
	var petals := 0
	for f in GameState.entities.flowers:
		petals += f.petals
	_emit("SNAPSHOT", {
		"time": int(Util.js_round(GameState.time)),
		"flowers": GameState.entities.flowers.size(),
		"totalPetals": petals,
		"groundPollen": GameState.grounded_pollen_count(),
		"bank": GameState.pollen_bank,
		"afids": GameState.entities.afids.size(),
		"snails": GameState.entities.snails.size(),
		"upgrades": GameState.upgrades.duplicate(),
	})

func economy(type: String, amount: float, source: String) -> void:
	_emit("ECONOMY", { "type": type, "amount": amount, "source": source,
		"bank": GameState.pollen_bank, "time": int(Util.js_round(GameState.time)) })

func _emit(kind: String, data: Dictionary) -> void:
	logged.emit(kind, data)
	if not quiet:
		print("[%s] %s" % [kind, JSON.stringify(data)])
