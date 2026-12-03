# ═══════════════════════════════════════════════════════════════
# MAIN — game loop and start-up. Ported from js/main.js.
# ═══════════════════════════════════════════════════════════════
extends Node

var field: Node2D
var field_input: Control
var debug_panel: PanelContainer
var debug_label: Label
var shop: Control
var confirm: ConfirmationDialog

# Set by the screenshot tool to hold the scene still
var frozen := false

func _ready() -> void:
	_build()
	GameState.run_ended.connect(_on_run_ended)
	init_game()

func _build() -> void:
	field = Node2D.new()
	field.set_script(load("res://scripts/field.gd"))
	add_child(field)

	var ui := CanvasLayer.new()
	add_child(ui)

	# Clicks on the garden land here; the shop sits above it and takes its own
	field_input = Control.new()
	field_input.set_anchors_preset(Control.PRESET_FULL_RECT)
	field_input.mouse_filter = Control.MOUSE_FILTER_STOP
	field_input.mouse_default_cursor_shape = Control.CURSOR_CROSS
	field_input.gui_input.connect(_on_field_input)
	ui.add_child(field_input)

	debug_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.5)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	debug_panel.add_theme_stylebox_override("panel", sb)
	debug_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	debug_panel.visible = false
	debug_label = Label.new()
	debug_label.add_theme_font_override("font", Pen.font())
	debug_label.add_theme_font_size_override("font_size", 10)
	debug_label.add_theme_color_override("font_color", Color("#aaaaaa"))
	debug_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	debug_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	debug_panel.add_child(debug_label)
	ui.add_child(debug_panel)

	shop = Control.new()
	shop.set_script(load("res://scripts/shop.gd"))
	ui.add_child(shop)

	confirm = ConfirmationDialog.new()
	confirm.dialog_text = "Reset all save data?"
	confirm.title = "Garden Idle"
	confirm.confirmed.connect(_reset_save)
	ui.add_child(confirm)

func init_game() -> void:
	var loaded := SaveGame.read()

	# Spawn snail only if upgrade was purchased in a previous save
	if Economy.level("snail"):
		GameState.entities.snails.push_back(Snail.new(Snail.HOME_X))

	# Spawn beetle if purchased in a previous save
	if Economy.level("beetle") and GameState.entities.beetles.is_empty():
		var beetle := DungBeetle.new(Config.CANVAS_W / 2.0)
		beetle.state = "patrolling"
		GameState.entities.beetles.push_back(beetle)

	# If shop was revealed in save, open it
	if GameState.shop_revealed:
		shop.open_shop()

	# Ensure at least one grass visible on load/start — it grows from the beginning
	# so the first session teaches "click green things" before anything else.
	if GameState.entities.grass.is_empty():
		Spawner.try_spawn_grass()

	GameLog.start_session()

	print("[INIT] ", "Save loaded" if loaded else "Fresh start", " ",
		JSON.stringify({ "bank": GameState.pollen_bank, "upgrades": GameState.upgrades }))

static func _alive(e) -> bool:
	return not e.dead

# One tick of the game, dt in seconds (already capped)
static func step(dt: float) -> void:
	if GameState.run_over: # v1.2: the garden stops at the goal
		return
	GameState.time += dt
	GameState.run_time += dt

	# Plant crowding → health targets (before flowers update)
	Spacing.update_crowding()

	# Update all entities
	var e: Dictionary = GameState.entities
	for k in ["seeds", "flowers", "pollen", "afids", "snails", "debris", "beetles", "grass"]:
		for ent in e[k]:
			ent.update(dt)

	# Remove dead entities
	for k in ["seeds", "flowers", "pollen", "afids", "debris", "grass"]:
		e[k] = e[k].filter(_alive)

	Spawner.update_afid_spawner(dt)
	Spawner.update_grass_spawner(dt)
	Spawner.update_ambient(dt)
	Effects.update(dt)
	Chain.update(dt)

	# Pollen box wiggle decay
	if GameState.pollen_box_wiggle > 0.0:
		GameState.pollen_box_wiggle = maxf(0.0, GameState.pollen_box_wiggle - dt * 2.0)

	# Auto-save
	GameState.last_save += dt * 1000.0
	if GameState.last_save >= Config.SAVE_INTERVAL:
		GameState.last_save = 0.0
		SaveGame.write()

	# Playtest log snapshot
	GameLog.tick(dt)

func _process(delta: float) -> void:
	if frozen:
		return
	var dt := minf(delta, 0.1) # cap to prevent spiral
	step(dt)

	# Cursor changes on hover over clickables (the sky isn't one)
	var m := field_input.get_local_mouse_position()
	GameState.mouse_pos = m
	var hit := ClickRules.pick(m.x, m.y)
	var clickable: bool = not hit.is_empty() and hit.kind != "sky" and not GameState.run_over
	field_input.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if clickable else Control.CURSOR_CROSS

	if GameState.debug_mode:
		debug_label.text = Renderer.debug_text(Engine.get_frames_per_second())
		var w := minf(Pen.font().get_string_size(debug_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 2.0, Config.CANVAS_W - 32.0)
		debug_label.custom_minimum_size.x = w
		debug_panel.reset_size()
		debug_panel.position = Vector2(8, Config.CANVAS_H - 8.0 - debug_panel.size.y)
	debug_panel.visible = GameState.debug_mode

func _on_field_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = ev.position
		ClickRules.handle_click(p.x, p.y)

func _unhandled_key_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed and not ev.echo):
		return
	# Debug toggle: press D
	if ev.keycode == KEY_D:
		GameState.debug_mode = not GameState.debug_mode
	# Reset save: Ctrl+R (with confirmation)
	if ev.keycode == KEY_R and ev.ctrl_pressed:
		confirm.popup_centered()

func _on_run_ended() -> void:
	SaveGame.write()
	shop.hide_shop()

func _reset_save() -> void:
	GameLog.event("save_reset")
	SaveGame.erase()
	GameState.reset_all()
	get_tree().reload_current_scene()

func _notification(what: int) -> void:
	# A browser tab just closes; a desktop window can save on the way out
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not frozen:
		SaveGame.write()
		GameLog.end_session("closed")
