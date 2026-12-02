# ═══════════════════════════════════════════════════════════════
# SHOP UI — ported from js/shop.js and the shop CSS in index.html.
# A sidebar on the right edge with the Ladybug Court's ambassador on top and
# the upgrade list below. It slides out when opened and tucks itself away a
# second after the mouse leaves, leaving a "Shop" tab to hover.
# ═══════════════════════════════════════════════════════════════
extends Control

const SIDEBAR_W := 220.0
const BORDER_W := 3.0
const HIDE_DELAY := 1.0           # s before auto-hide
const OPEN_TIME := 0.4            # cubic-bezier(0.34, 1.56, 0.64, 1)
const HIDE_TIME := 3.2            # cubic-bezier(0.4, 0, 0.2, 1)
const TAB_W := 28.0
const TAB_H := 80.0

const BG_TOP := Color("#3e2723")
const BG_BOTTOM := Color("#4e342e")
const BORDER := Color("#6d4c41")
const AMBER := Color("#ffcc80")

var sidebar: Control
var tab: Control
var ambassador: Control
var speech: Label
var list_box: VBoxContainer
var scroll: ScrollContainer

var is_open := false
var hide_timer := -1.0
var _anim_from := 0.0
var _anim_to := 0.0
var _anim_t := 0.0
var _anim_dur := 0.0
var _anim_curve := [0.0, 0.0, 1.0, 1.0]
var _over_sidebar := false
var _over_tab := false
var _tab_hover := false
var _last_list_update := -1.0
var _last_speech_key := ""
var _rows := {}          # id -> row Control
var _row_order: Array = []

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_tab()
	_build_sidebar()
	sidebar.position.x = Config.CANVAS_W # hidden
	GameState.shop_reveal.connect(open_shop)

# ── building ───────────────────────────────────────────────────
static func ui_font(bold := false, italic := false) -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Segoe UI", "Inter", "DejaVu Sans", "sans-serif"])
	f.font_weight = 700 if bold else 400
	f.font_italic = italic
	return f

static func make_label(text: String, size: int, col: Color, bold := false, italic := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", ui_font(bold, italic))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func gradient_rect(w: float, h: float) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, BG_TOP)
	g.set_color(1, BG_BOTTOM)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 128
	var tr := TextureRect.new()
	tr.texture = gt
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.size = Vector2(w, h)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

func _build_tab() -> void:
	tab = Control.new()
	tab.size = Vector2(TAB_W, TAB_H)
	tab.position = Vector2(Config.CANVAS_W - TAB_W, (Config.CANVAS_H - TAB_H) / 2.0)
	tab.mouse_filter = Control.MOUSE_FILTER_STOP
	tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tab.visible = false
	tab.draw.connect(_draw_tab)
	add_child(tab)
	# Vertical text, reading top to bottom like CSS writing-mode: vertical-rl
	var l := make_label("🐞 Shop", 16, AMBER)
	l.add_theme_constant_override("letter_spacing", 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = Vector2(TAB_H, TAB_W)
	l.rotation = PI / 2.0
	l.position = Vector2(TAB_W, 0)
	tab.add_child(l)

func _draw_tab() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#5d4037") if _tab_hover else BG_TOP
	sb.border_color = BORDER
	sb.set_border_width_all(2)
	sb.border_width_right = 0
	sb.corner_radius_top_left = 8
	sb.corner_radius_bottom_left = 8
	sb.anti_aliasing = true
	if not _tab_hover:
		# linear-gradient(#3e2723 → #4e342e): draw the gradient, then the border
		var inner := StyleBoxFlat.new()
		inner.bg_color = BG_TOP
		inner.corner_radius_top_left = 8
		inner.corner_radius_bottom_left = 8
		tab.draw_style_box(inner, Rect2(Vector2.ZERO, tab.size))
		var pts := PackedVector2Array([Vector2(8, 2), Vector2(TAB_W, 2), Vector2(TAB_W, TAB_H - 2), Vector2(8, TAB_H - 2)])
		tab.draw_polygon(pts, PackedColorArray([BG_TOP, BG_TOP, BG_BOTTOM, BG_BOTTOM]))
		sb.draw_center = false
	tab.draw_style_box(sb, Rect2(Vector2.ZERO, tab.size))

func _build_sidebar() -> void:
	sidebar = Control.new()
	sidebar.size = Vector2(SIDEBAR_W, Config.CANVAS_H)
	sidebar.clip_contents = true
	sidebar.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(sidebar)
	sidebar.add_child(gradient_rect(SIDEBAR_W, Config.CANVAS_H))
	var border := ColorRect.new()
	border.color = BORDER
	border.size = Vector2(BORDER_W, Config.CANVAS_H)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sidebar.add_child(border)

	# Ambassador area: 130 tall, 160x110 drawing centred with 10px padding
	var area := Control.new()
	area.position = Vector2(BORDER_W, 0)
	area.size = Vector2(SIDEBAR_W, 130)
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sidebar.add_child(area)
	ambassador = Control.new()
	ambassador.position = Vector2((SIDEBAR_W - 160.0) / 2.0, 10)
	ambassador.size = Vector2(160, 110)
	ambassador.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ambassador.draw.connect(func(): draw_ambassador(Pen.new(ambassador), GameState.time))
	area.add_child(ambassador)
	speech = make_label("", 11, AMBER, false, true)
	speech.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	speech.position = Vector2(10, 130 - 4 - 30)
	speech.size = Vector2(SIDEBAR_W - 20, 30)
	area.add_child(speech)
	var rule := ColorRect.new()
	rule.color = Color("#5d4037")
	rule.position = Vector2(BORDER_W, 130)
	rule.size = Vector2(SIDEBAR_W, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sidebar.add_child(rule)

	# Upgrade list
	scroll = ScrollContainer.new()
	scroll.position = Vector2(BORDER_W, 132)
	scroll.size = Vector2(SIDEBAR_W - BORDER_W, Config.CANVAS_H - 132)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_style_scrollbar(scroll.get_v_scroll_bar())
	sidebar.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	margin.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(margin)
	list_box = VBoxContainer.new()
	list_box.add_theme_constant_override("separation", 6)
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.mouse_filter = Control.MOUSE_FILTER_PASS
	margin.add_child(list_box)

# ── one upgrade row ────────────────────────────────────────────
func _make_row(id: String) -> PanelContainer:
	var row := PanelContainer.new()
	row.name = id
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(vb)
	var name_l := make_label("", 13, AMBER, true)
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var desc_l := make_label("", 10, Color("#bcaaa4"))
	desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var flavor_l := make_label("", 10, Color("#d7ccc8"), false, true)
	flavor_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	flavor_l.visible = false
	var cost_l := make_label("", 11, Color("#ffe082"))
	for l in [name_l, desc_l, flavor_l, cost_l]:
		vb.add_child(l)
	row.set_meta("labels", [name_l, desc_l, flavor_l, cost_l])
	row.set_meta("hover", false)
	row.set_meta("enabled", true)
	row.gui_input.connect(func(ev): _on_row_input(id, ev))
	_style_row(row)
	return row

func _style_row(row: PanelContainer) -> void:
	var sb := StyleBoxFlat.new()
	var hover: bool = row.get_meta("hover")
	var enabled: bool = row.get_meta("enabled")
	sb.bg_color = Color("#6d4c41") if hover else Color("#5d4037")
	sb.border_color = Color("#795548")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.anti_aliasing = true
	row.add_theme_stylebox_override("panel", sb)
	row.modulate.a = 1.0 if enabled else 0.5
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_FORBIDDEN
	var labels: Array = row.get_meta("labels")
	labels[2].visible = hover and labels[2].text != ""

func _on_row_input(id: String, ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	if id == "prestige":
		var cost := Economy.prestige_cost()
		if GameState.pollen_bank < cost:
			return
		if not Economy.spend_pollen(cost, "prestige"):
			return
		Economy.do_prestige()
	else:
		if not Economy.buy(Economy.find_upgrade(id)):
			return
	render_upgrade_list()
	SaveGame.write()

# What the list should show now: [id, name, desc, flavor, cost, enabled]
static func list_entries() -> Array:
	var out: Array = []
	for upg in Economy.upgrades():
		# Hide if it requires another upgrade that hasn't been bought
		if upg.has("requires") and not Economy.level(upg.requires):
			continue
		var lvl := Economy.level(upg.id)
		# Hide if already at max level
		if upg.has("maxLevel") and lvl >= upg.maxLevel:
			continue
		var cost := Economy.upgrade_cost(upg)
		var title: String = upg.name
		if upg.get("maxLevel", 0) != 1:
			title += " (Lv.%d%s)" % [lvl, ("/%d" % upg.maxLevel) if upg.has("maxLevel") else ""]
		out.push_back([upg.id, title, Economy.upgrade_desc_line(upg), upg.get("flavor", ""),
			"Cost: %d pollen" % cost, GameState.pollen_bank >= cost])
	# Prestige — rendered separately: its cost comes from the prestige count and
	# buying it wipes the upgrades entirely.
	if Economy.is_prestige_visible():
		var cost := Economy.prestige_cost()
		var next_tier: int = GameState.prestige + 1
		out.push_back(["prestige", "Prestige (→ Tier %d)" % next_tier,
			"Reset the garden. " + ("Flowers begin to seed themselves on death." if next_tier == 1 else "Seed drop chance grows."),
			"", "Cost: %d pollen" % cost, GameState.pollen_bank >= cost])
	return out

func render_upgrade_list() -> void:
	var entries := list_entries()
	var ids: Array = entries.map(func(e): return e[0])
	if ids != _row_order:
		for c in list_box.get_children():
			list_box.remove_child(c)
			c.queue_free()
		_rows.clear()
		for id in ids:
			var row := _make_row(id)
			_rows[id] = row
			list_box.add_child(row)
		_row_order = ids
	for e in entries:
		var row: PanelContainer = _rows[e[0]]
		var labels: Array = row.get_meta("labels")
		labels[0].text = e[1]
		labels[1].text = e[2]
		labels[2].text = e[3]
		labels[3].text = e[4]
		row.set_meta("enabled", e[5])
		_style_row(row)

# ── open / hide ────────────────────────────────────────────────
func open_shop() -> void:
	is_open = true
	tab.visible = false
	_slide_to(Config.CANVAS_W - SIDEBAR_W, OPEN_TIME, [0.34, 1.56, 0.64, 1.0])
	render_upgrade_list()
	hide_timer = HIDE_DELAY

func hide_shop() -> void:
	is_open = false
	_slide_to(Config.CANVAS_W, HIDE_TIME, [0.4, 0.0, 0.2, 1.0])
	if GameState.shop_revealed:
		tab.visible = true

func _slide_to(x: float, dur: float, curve: Array) -> void:
	_anim_from = sidebar.position.x
	_anim_to = x
	_anim_t = 0.0
	_anim_dur = dur
	_anim_curve = curve

# CSS cubic-bezier timing function: progress for time fraction u
static func cubic_bezier(u: float, x1: float, y1: float, x2: float, y2: float) -> float:
	if u <= 0.0:
		return 0.0
	if u >= 1.0:
		return 1.0
	var t := u
	for i in 8: # Newton on x(t) = u
		var x := 3.0 * (1.0 - t) * (1.0 - t) * t * x1 + 3.0 * (1.0 - t) * t * t * x2 + t * t * t
		var dx := 3.0 * (1.0 - t) * (1.0 - t) * x1 + 6.0 * (1.0 - t) * t * (x2 - x1) + 3.0 * t * t * (1.0 - x2)
		if absf(dx) < 1e-6:
			break
		t = clampf(t - (x - u) / dx, 0.0, 1.0)
	return 3.0 * (1.0 - t) * (1.0 - t) * t * y1 + 3.0 * (1.0 - t) * t * t * y2 + t * t * t

func _process(delta: float) -> void:
	# Slide animation
	if _anim_t < _anim_dur:
		_anim_t = minf(_anim_t + delta, _anim_dur)
		var k := cubic_bezier(_anim_t / _anim_dur, _anim_curve[0], _anim_curve[1], _anim_curve[2], _anim_curve[3])
		sidebar.position.x = lerpf(_anim_from, _anim_to, k)

	# Hover tracking, standing in for mouseenter / mouseleave
	var m := get_viewport().get_mouse_position()
	var in_view := Rect2(Vector2.ZERO, Vector2(Config.CANVAS_W, Config.CANVAS_H)).has_point(m)
	var over_sidebar := in_view and sidebar.get_global_rect().has_point(m)
	var over_tab := in_view and tab.visible and tab.get_global_rect().has_point(m)
	if over_tab and not _over_tab and GameState.shop_revealed:
		open_shop()
	if over_sidebar and not _over_sidebar:
		# Catching it mid-hide slides it back out from wherever it is
		if GameState.shop_revealed and not is_open:
			open_shop()
		hide_timer = -1.0
	if not over_sidebar and _over_sidebar:
		hide_timer = HIDE_DELAY
	_over_sidebar = over_sidebar
	_over_tab = over_tab
	if _tab_hover != over_tab:
		_tab_hover = over_tab
		tab.queue_redraw()
	for id in _rows:
		var row: PanelContainer = _rows[id]
		var h := over_sidebar and row.get_global_rect().has_point(m) and scroll.get_global_rect().has_point(m)
		if h != row.get_meta("hover"):
			row.set_meta("hover", h)
			_style_row(row)

	if hide_timer >= 0.0:
		hide_timer -= delta
		if hide_timer < 0.0:
			hide_shop()

	# Update shop button states
	if GameState.shop_revealed and GameState.time - _last_list_update > 0.5:
		_last_list_update = GameState.time
		render_upgrade_list()

	# Ambassador animation + speech
	if GameState.shop_revealed:
		ambassador.queue_redraw()
		update_speech()

# ── ambassador ─────────────────────────────────────────────────
static func speech_for_state() -> Array:
	var plot_level: int = GameState.upgrades.get("garden_plots", 0) + Config.STARTING_PLOTS
	if Economy.level("beetle") > 0:
		return ["beetle", "The garden grows strong!"]
	if GameState.afid_kills > 0:
		return ["kills", "Spotted you squishing bugs!"]
	if plot_level >= 5:
		return ["afids", "Watch out — something approaches..."]
	if plot_level >= 3:
		return ["growing", "Your garden is coming along nicely!"]
	return ["welcome", "Welcome to the garden!"]

func update_speech() -> void:
	var s := speech_for_state()
	if s[0] != _last_speech_key:
		_last_speech_key = s[0]
		speech.text = s[1]

static func draw_ambassador(pen: Pen, time: float) -> void:
	var cx := 80.0
	var cy := 55.0
	var ink := Color("#1a1a1a")
	pen.save()
	# Gentle bob
	pen.translate(0, sin(time * 1.5) * 2.0)

	# Legs (under body)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var leg_x := cx + side * (8.0 + i * 8.0)
			var leg_y := cy + 18.0
			var wobble := sin(time * 3.0 + i + side) * 3.0
			pen.line(leg_x, cy + 10.0, leg_x + side * 5.0 + wobble, leg_y + wobble, ink, 2.0)

	# Body (oval)
	pen.fill_ellipse(cx, cy, 28, 18, Color("#e53935"))
	pen.stroke_ellipse(cx, cy, 28, 18, Color("#b71c1c"), 1.5)
	# Center line
	pen.line(cx, cy - 18.0, cx, cy + 18.0, ink, 2.0)
	# Spots
	for s in [[-12, -5, 4], [10, -3, 3.5], [-8, 7, 3], [13, 8, 3.5], [-15, 2, 2.5], [7, -10, 2.5]]:
		pen.fill_circle(cx + s[0], cy + s[1], s[2], ink)
	# Head
	pen.fill_circle(cx, cy - 20.0, 10, ink)
	# Eyes
	pen.fill_circle(cx - 4.0, cy - 22.0, 3, Color.WHITE)
	pen.fill_circle(cx + 4.0, cy - 22.0, 3, Color.WHITE)
	pen.fill_circle(cx - 3.5, cy - 22.0, 1.5, ink)
	pen.fill_circle(cx + 4.5, cy - 22.0, 1.5, ink)

	# Antennae
	var aw := sin(time * 2.0) * 4.0
	pen.polyline(Pen.quad(Vector2(cx - 5, cy - 28), Vector2(cx - 12 + aw, cy - 42), Vector2(cx - 8 + aw, cy - 46), 12), ink, 1.5)
	pen.polyline(Pen.quad(Vector2(cx + 5, cy - 28), Vector2(cx + 12 - aw, cy - 42), Vector2(cx + 8 - aw, cy - 46), 12), ink, 1.5)
	# Antenna tips
	pen.fill_circle(cx - 8.0 + aw, cy - 46.0, 2.5, ink)
	pen.fill_circle(cx + 8.0 - aw, cy - 46.0, 2.5, ink)

	# Arms (waving)
	var arm_wave := sin(time * 2.5) * 0.3
	pen.polyline(Pen.quad(Vector2(cx - 28, cy - 2), Vector2(cx - 40, cy - 15 + sin(time * 3.0) * 5.0), Vector2(cx - 35, cy - 25), 14), ink, 2.5)
	pen.polyline(Pen.quad(Vector2(cx + 28, cy - 2), Vector2(cx + 40, cy - 10 + arm_wave * 10.0), Vector2(cx + 38, cy + 5), 14), ink, 2.5)
	pen.restore()

# Same look as the web page's scrollbar: 6px, thumb #795548 on track #3e2723
static func _style_scrollbar(bar: VScrollBar) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#3e2723")
	track.content_margin_left = 3
	track.content_margin_right = 3
	var thumb := StyleBoxFlat.new()
	thumb.bg_color = Color("#795548")
	thumb.set_corner_radius_all(3)
	thumb.content_margin_left = 3
	thumb.content_margin_right = 3
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("scroll_focus", track)
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(k, thumb)
	bar.custom_minimum_size.x = 6
