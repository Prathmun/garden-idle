# ═══════════════════════════════════════════════════════════════
# RENDERING PIPELINE — ported from js/renderer.js. Draw order: sky, clouds,
# ground, rocks, band markers, depth-sorted entities, pollen box, effects,
# AFID timer bar, run meter, chain cursor aura, end card.
# ═══════════════════════════════════════════════════════════════
class_name Renderer

# HOMESICKNESS BAND MARKERS — placeholder tell so you can see where the
# charge bumps are. One flag per unlocked band line; brightens once the
# snail has crossed it this trip.
static func render_band_markers(pen: Pen) -> void:
	var lvl := Economy.level("snail_range")
	var snails: Array = GameState.entities.snails
	if snails.is_empty() or lvl <= 0:
		return
	var crossed: int = snails[0].charge_steps()
	var gy := Config.GROUND_Y
	for k in range(1, lvl + 1):
		var fx := Snail.BOX_CX + k * Snail.BAND
		pen.line(fx, gy + 6.0, fx, gy - 16.0, Util.rgb(90, 60, 30, 0.45), 1.5)
		var flag_col := Util.rgb(232, 123, 160, 0.85) if k <= crossed else Util.rgb(232, 123, 160, 0.35)
		pen.fill_poly(PackedVector2Array([Vector2(fx, gy - 16.0), Vector2(fx + 10.0, gy - 12.5), Vector2(fx, gy - 9.0)]), flag_col)

static func render_pollen_box(pen: Pen) -> void:
	var bx := Config.BOX_X
	var by := Config.BOX_Y
	var bw := Config.BOX_W
	var bh := Config.BOX_H
	var wig: float = GameState.pollen_box_wiggle
	pen.save()
	# Wiggle animation
	if wig > 0.0:
		pen.translate(sin(wig * 30.0) * wig * 5.0, 0)
	# Box body
	var edge := Color("#6B4F10")
	pen.fill_rect(bx, by, bw, bh, Color("#8B6914"))
	pen.stroke_rect(bx, by, bw, bh, edge, 2.0)
	# Box front shading
	pen.fill_rect(bx, by + bh * 0.6, bw, bh * 0.4, Color(0, 0, 0, 0.1))
	# Lid
	var lid := 3.0 if wig > 0.1 else 0.0
	var lid_pts := PackedVector2Array([Vector2(bx - 3.0, by - lid), Vector2(bx + bw + 3.0, by - lid),
		Vector2(bx + bw - 2.0, by - 10.0 - lid), Vector2(bx + 2.0, by - 10.0 - lid)])
	pen.fill_poly(lid_pts, Color("#A07830"))
	pen.stroke_poly(lid_pts, edge, 2.0)
	# Pollen count on box
	pen.text(Economy.format_pollen(GameState.pollen_bank), bx + bw / 2.0, by + bh / 2.0 + 4.0, 12, Color("#FFE082"), "center", true)
	pen.restore()

# RUN METER (v1.2) — top center, pollen earned toward the goal, from the start
const METER_W := 360.0
const METER_H := 20.0
const METER_Y := 12.0

static func render_run_meter(pen: Pen) -> void:
	var goal := float(Config.RUN_GOAL)
	var earned := minf(GameState.total_pollen_earned, goal)
	var f := earned / goal
	var x := (Config.CANVAS_W - METER_W) / 2.0
	var y := METER_Y
	pen.fill_rect(x - 2.0, y - 2.0, METER_W + 4.0, METER_H + 4.0, Color(0.24, 0.15, 0.08, 0.55))
	pen.fill_rect(x, y, METER_W, METER_H, Color(1, 1, 1, 0.18))
	if f > 0.0:
		pen.fill_rect_vgradient(x, y, METER_W * f, METER_H, Color("#FFE082"), Color("#E0A820"))
		# A soft shine that sweeps the filled part
		var sx := x + fmod(GameState.time * 60.0, METER_W * f + 40.0) - 20.0
		var w := minf(20.0, x + METER_W * f - sx)
		if w > 0.0 and sx >= x:
			pen.fill_rect(sx, y + 2.0, w, METER_H - 4.0, Color(1, 1, 1, 0.18))
	pen.stroke_rect(x, y, METER_W, METER_H, Color("#6B4F10"), 1.5)
	var label := "%s / %s pollen" % [Util.commas(int(floor(GameState.total_pollen_earned))), Util.commas(Config.RUN_GOAL)]
	pen.text(label, x + METER_W / 2.0, y + METER_H - 5.0, 13, Color("#3E2723"), "center", true)

# CHAIN CURSOR AURA (v1.2) — the bolt's colours round the cursor, fading in
# as the charge fills; crackling once it's ready
static func render_chain_aura(pen: Pen) -> void:
	if Economy.level("chain_lightning") <= 0 or GameState.run_over:
		return
	var m: Vector2 = GameState.mouse_pos
	if m.x < 0.0 or m.y < 0.0 or m.x > Config.CANVAS_W or m.y > Config.CANVAS_H:
		return
	var f := clampf(GameState.chain_charge / Economy.chain_cooldown(), 0.0, 1.0)
	var ready := f >= 1.0
	var a := f * f * 0.7 + (0.3 if ready else 0.0)
	var edge := Effects.BOLT_EDGE
	edge.a = 0.5 * a
	pen.glow(m.x, m.y, 10.0, 15.0, Color(edge.r, edge.g, edge.b, 0.25 * a))
	pen.stroke_circle(m.x, m.y, 13.0, edge, 3.0)
	pen.stroke_circle(m.x, m.y, 13.0, Color(1, 1, 1, 0.8 * a), 1.0)
	if ready:
		# Two little arcs crackling round the ring
		var t := GameState.time
		for k in 2:
			var ang := t * 3.0 + k * PI + sin(t * 17.0 + k) * 0.4
			var p0 := m + Vector2(cos(ang), sin(ang)) * 13.0
			var p1 := m + Vector2(cos(ang + 0.6), sin(ang + 0.6)) * 19.0
			var pts := Effects.jagged(p0, p1, 3.0)
			pen.polyline(pts, edge, 3.0, true)
			pen.polyline(pts, Color(1, 1, 1, 0.9), 1.0, true)

# END CARD (v1.2) — the garden has stopped at the goal
static func render_end_card(pen: Pen) -> void:
	if not GameState.run_over:
		return
	pen.fill_rect(0, 0, Config.CANVAS_W, Config.CANVAS_H, Color(0.1, 0.06, 0.03, 0.45))
	var w := 360.0
	var h := 190.0
	var x := (Config.CANVAS_W - w) / 2.0
	var y := (Config.CANVAS_H - h) / 2.0 - 20.0
	pen.fill_rect_vgradient(x, y, w, h, Color("#4e342e"), Color("#3e2723"))
	pen.stroke_rect(x, y, w, h, Color("#8d6e63"), 2.0)
	var cx := x + w / 2.0
	pen.text("The garden rests", cx, y + 42.0, 22, Color("#FFE082"), "center", true)
	pen.text("Run complete", cx, y + 66.0, 12, Color("#d7ccc8"), "center")
	pen.text("Time", x + 70.0, y + 108.0, 14, Color("#bcaaa4"))
	pen.text(Util.clock(GameState.run_time), x + w - 70.0, y + 108.0, 14, Color("#FFF8E1"), "right", true)
	pen.text("Pollen earned", x + 70.0, y + 136.0, 14, Color("#bcaaa4"))
	pen.text(Util.commas(int(floor(GameState.total_pollen_earned))), x + w - 70.0, y + 136.0, 14, Color("#FFF8E1"), "right", true)
	pen.text("Ctrl+R starts a new garden", cx, y + h - 16.0, 10, Color("#a1887f"), "center")

static func all_entities() -> Array:
	var e: Dictionary = GameState.entities
	var all: Array = []
	for k in ["flowers", "seeds", "pollen", "afids", "snails", "debris", "beetles", "grass"]:
		all.append_array(e[k])
	return all

static func render(pen: Pen) -> void:
	var W := Config.CANVAS_W
	# Sky gradient
	pen.fill_rect_vgradient(0, 0, W, Config.GROUND_Y, Config.SKY_TOP, Config.SKY_BOTTOM)
	# Ambient clouds
	for cloud in GameState.ambient_clouds:
		cloud.render(pen)
	# Ground gradient
	pen.fill_rect_vgradient(0, Config.GROUND_Y, W, Config.GROUND_H, Config.GROUND_TOP, Config.GROUND_BOTTOM)
	# Dirt texture rocks
	for rock in GameState.dirt_rocks:
		pen.fill_poly(rock.verts, rock.color)
	# Ground line highlight
	pen.line(0, Config.GROUND_Y, W, Config.GROUND_Y, Color(1, 1, 1, 0.15), 1.0)
	# Snail band markers (behind everything on the ground)
	render_band_markers(pen)

	# Depth sort by y; ties keep list order, like the JS stable sort
	var all := all_entities()
	var keyed: Array = []
	for i in all.size():
		keyed.push_back([all[i].y, i])
	keyed.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	for k in keyed:
		all[k[1]].render(pen)

	# Pollen box — top layer so the count stays readable when you plant over it
	render_pollen_box(pen)
	# Snail turn-in effects play over the box
	Effects.render(pen)

	# AFID spawn timer bar — visible when AFIDs are active
	if GameState.afid_spawn_interval > 0.0:
		var bar_w := W - 40.0
		var bar_h := 10.0
		var bar_x := 20.0
		var bar_y := 50.0
		pen.fill_rect(bar_x, bar_y, bar_w, bar_h, Color(0, 0, 0, 0.3))
		# Fill — cool to warm as next AFID approaches
		var fill := clampf(GameState.afid_spawn_timer / GameState.afid_spawn_interval, 0.0, 1.0)
		var r := Util.js_round(Util.lerpc(80, 220, fill))
		var g := Util.js_round(Util.lerpc(140, 50, fill))
		pen.fill_rect(bar_x, bar_y, bar_w * fill, bar_h, Util.rgb(r, g, 50))
		pen.stroke_rect(bar_x, bar_y, bar_w, bar_h, Color(1, 1, 1, 0.25), 1.0)
		# Label
		var sec_left := Util.fixed1((GameState.afid_spawn_interval - GameState.afid_spawn_timer) / 1000.0)
		var per_sec := "%d" % Util.js_round(GameState.afid_spawn_interval / 1000.0)
		pen.text("AFID every %ss  |  next: %ss" % [per_sec, sec_left], bar_x, bar_y - 4.0, 10, Color(1, 1, 1, 0.65))
		# Small AFID icon at fill position
		var mx := bar_x + bar_w * fill
		pen.fill_ellipse(mx, bar_y + bar_h + 7.0, 5, 3.5, Color("#c45c2c"))
		pen.stroke_ellipse(mx, bar_y + bar_h + 7.0, 5, 3.5, Color("#8b3a1a"), 0.8)
		pen.line(mx - 2.0, bar_y + bar_h + 3.0, mx - 4.0, bar_y + bar_h, Color("#6b2a12"), 1.0)
		pen.line(mx + 2.0, bar_y + bar_h + 3.0, mx + 4.0, bar_y + bar_h, Color("#6b2a12"), 1.0)

	render_run_meter(pen)
	render_chain_aura(pen)
	render_end_card(pen)

# Debug panel text (press D)
static func debug_text(fps: float) -> String:
	var interval := Util.fixed1(GameState.afid_spawn_interval / 1000.0) + "s" if GameState.afid_spawn_interval > 0.0 else "off"
	var snails: Array = GameState.entities.snails
	var living: Array = GameState.entities.flowers.filter(func(f): return f.state != "dying")
	var avg_health := "—"
	if not living.is_empty():
		var sum := 0.0
		for f in living:
			sum += f.health
		avg_health = "%d%%" % Util.js_round(sum / living.size() * 100.0)
	var snail_line := "Snail: —"
	if not snails.is_empty():
		var s = snails[0]
		snail_line = "Snail: %d/%d · charge %d/%d ×%s" % [s.carrying, s.capacity, s.charge_steps(),
			Economy.level("snail_range"), Util.fixed1(s.multiplier())]
	return " | ".join(PackedStringArray([
		snail_line,
		"Garden health: " + avg_health,
		"Flowers: %d" % GameState.entities.flowers.size(),
		"Pollen (ground): %d" % GameState.grounded_pollen_count(),
		"AFIDs: %d" % GameState.entities.afids.size(),
		"Cycle: " + interval,
		"Seeds: %d" % GameState.entities.seeds.size(),
		"Beetles: %d" % GameState.entities.beetles.size(),
		"AFID Kills: %d" % GameState.afid_kills,
		"Run: %s" % Util.clock(GameState.run_time),
		"Chain: %s" % (("ready" if GameState.chain_ready() else Util.fixed1(Economy.chain_cooldown() - GameState.chain_charge) + "s") if Economy.level("chain_lightning") else "—"),
		"FPS: %d" % Util.js_round(fps),
	]))
