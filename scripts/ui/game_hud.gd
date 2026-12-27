extends Control

## Screen-space HUD and menu. This Control lives under a CanvasLayer,
## independent from the world Camera2D.

signal joystick_changed(direction: Vector2)
signal brake_changed(active: bool)
signal start_requested
signal restart_requested
signal settings_requested
signal upgrade_selected(upgrade_id: String)
signal pause_requested

const JOYSTICK_RADIUS := 62.0
const JOYSTICK_KNOB_RADIUS := 23.0

var game_started := false
var game_over := false
var player_mass := 1.0
var evolution_stage := "STAGE 01 • FRAGMENT"
var collected_count := 0
var player_integrity := 100.0
var score := 0
var best_score := 0

var joystick_touch_id := -1
var brake_touch_id := -1
var joystick_origin := Vector2.ZERO
var joystick_direction := Vector2.ZERO
var brake_active := false
var mouse_joystick_active := false
var mouse_brake_active := false

var menu_panel: PanelContainer
var new_expedition_button: Button
var settings_button: Button
var pause_button: Button
var upgrade_panel: PanelContainer
var upgrade_buttons_container: HBoxContainer
var lifetime_expeditions := 0
var lifetime_collected := 0
var lifetime_protoplanets := 0
var expedition_victory := false
var objective_title := "RECOLECTA MATERIA"
var objective_progress := 0.0
var objective_target := 6.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	focus_mode = Control.FOCUS_NONE
	_build_main_menu()
	_build_pause_button()
	_build_upgrade_panel()
	_update_menu_visibility()
	queue_redraw()

func _build_main_menu() -> void:
	menu_panel = PanelContainer.new()
	menu_panel.name = "MainMenuPanel"
	menu_panel.anchor_left = 0.045
	menu_panel.anchor_top = 0.105
	menu_panel.anchor_right = 0.49
	menu_panel.anchor_bottom = 0.895
	menu_panel.offset_left = 0.0
	menu_panel.offset_top = 0.0
	menu_panel.offset_right = 0.0
	menu_panel.offset_bottom = 0.0
	menu_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.008, 0.022, 0.052, 0.82)
	panel_style.border_color = Color(0.18, 0.62, 0.92, 0.72)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(18)
	panel_style.content_margin_left = 28.0
	panel_style.content_margin_right = 28.0
	panel_style.content_margin_top = 24.0
	panel_style.content_margin_bottom = 24.0
	menu_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(menu_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 4)
	margin.add_theme_constant_override("margin_right", 4)
	margin.add_theme_constant_override("margin_top", 2)
	margin.add_theme_constant_override("margin_bottom", 2)
	menu_panel.add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	margin.add_child(layout)

	var eyebrow := Label.new()
	eyebrow.text = "DEEP SPACE SURVIVAL PROGRAM  /  SECTOR 01"
	eyebrow.add_theme_font_size_override("font_size", 11)
	eyebrow.add_theme_color_override("font_color", Color(0.35, 0.78, 1.0))
	layout.add_child(eyebrow)

	var emblem := TextureRect.new()
	emblem.name = "AsteroidEmblem"
	emblem.texture = load("res://assets/ui/asteroid_emblem.svg")
	emblem.custom_minimum_size = Vector2(0.0, 84.0)
	emblem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	layout.add_child(emblem)

	var title := Label.new()
	title.text = "ASTEROID\nSURVIVOR"
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
	title.add_theme_color_override("font_shadow_color", Color(0.08, 0.48, 0.82, 0.55))
	title.add_theme_constant_override("shadow_offset_x", 1)
	title.add_theme_constant_override("shadow_offset_y", 2)
	layout.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "SURVIVE  •  EXPLORE  •  EVOLVE"
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", Color(0.38, 0.82, 1.0))
	layout.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size.y = 10.0
	layout.add_child(spacer)

	var description := Label.new()
	description.text = "Un fragmento. Un universo hostil.\nTu viaje para convertirte en un mundo comienza aqui."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 15)
	description.add_theme_color_override("font_color", Color(0.68, 0.79, 0.91))
	layout.add_child(description)

	var record_label := Label.new()
	record_label.name = "RecordLabel"
	record_label.text = "BEST GROWTH  000000"
	record_label.add_theme_font_size_override("font_size", 13)
	record_label.add_theme_color_override("font_color", Color(0.55, 0.72, 0.9))
	layout.add_child(record_label)

	var flexible_space := Control.new()
	flexible_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(flexible_space)

	new_expedition_button = _make_menu_button("▶   NUEVA EXPEDICION", true)
	new_expedition_button.name = "NewExpeditionButton"
	new_expedition_button.pressed.connect(_on_new_expedition_pressed)
	layout.add_child(new_expedition_button)

	settings_button = _make_menu_button("⚙   AJUSTES", false)
	settings_button.name = "SettingsButton"
	settings_button.pressed.connect(_on_settings_pressed)
	layout.add_child(settings_button)

	var footer := Label.new()
	footer.text = "ANDROID  •  OFFLINE EXPEDITION"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 10)
	footer.add_theme_color_override("font_color", Color(0.35, 0.51, 0.68))
	layout.add_child(footer)

func _build_pause_button() -> void:
	pause_button = Button.new()
	pause_button.name = "PauseButton"
	pause_button.text = "Ⅱ"
	pause_button.anchor_left = 1.0
	pause_button.anchor_right = 1.0
	pause_button.offset_left = -78.0
	pause_button.offset_right = -24.0
	pause_button.offset_top = 16.0
	pause_button.offset_bottom = 66.0
	pause_button.visible = false
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.add_theme_font_size_override("font_size", 23)
	pause_button.add_theme_color_override("font_color", Color(0.91, 0.97, 1.0))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.012, 0.04, 0.075, 0.88)
	style.border_color = Color(0.26, 0.65, 0.86, 0.78)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	pause_button.add_theme_stylebox_override("normal", style)
	pause_button.pressed.connect(_on_pause_pressed)
	add_child(pause_button)

func _on_pause_pressed() -> void:
	pause_requested.emit()

func _build_upgrade_panel() -> void:
	upgrade_panel = PanelContainer.new()
	upgrade_panel.name = "UpgradeSelectionPanel"
	upgrade_panel.anchor_left = 0.13
	upgrade_panel.anchor_top = 0.20
	upgrade_panel.anchor_right = 0.87
	upgrade_panel.anchor_bottom = 0.80
	upgrade_panel.visible = false
	upgrade_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.008, 0.025, 0.058, 0.97)
	panel_style.border_color = Color(0.20, 0.78, 1.0, 0.92)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(18)
	panel_style.content_margin_left = 22.0
	panel_style.content_margin_right = 22.0
	panel_style.content_margin_top = 20.0
	panel_style.content_margin_bottom = 20.0
	upgrade_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(upgrade_panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 16)
	upgrade_panel.add_child(layout)
	var title := Label.new()
	title.text = "OBJETIVO COMPLETADO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", Color(0.58, 0.88, 1.0))
	layout.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "SELECCIONA UNA MEJORA PARA CONTINUAR LA EXPEDICION"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color(0.70, 0.82, 0.94))
	layout.add_child(subtitle)
	upgrade_buttons_container = HBoxContainer.new()
	upgrade_buttons_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upgrade_buttons_container.add_theme_constant_override("separation", 12)
	layout.add_child(upgrade_buttons_container)

func show_upgrade_offer(choices: Array) -> void:
	for child in upgrade_buttons_container.get_children():
		child.queue_free()
	for choice in choices:
		var button := Button.new()
		button.text = str(choice.get("name", "UPGRADE")) + "\n\n" + str(choice.get("description", ""))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0.0, 150.0)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 16)
		button.add_theme_color_override("font_color", Color(0.90, 0.97, 1.0))
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.035, 0.12, 0.21, 0.98)
		style.border_color = Color(0.18, 0.58, 0.78, 0.9)
		style.set_border_width_all(1)
		style.set_corner_radius_all(12)
		button.add_theme_stylebox_override("normal", style)
		var hover := style.duplicate() as StyleBoxFlat
		hover.bg_color = Color(0.055, 0.22, 0.34, 1.0)
		button.add_theme_stylebox_override("hover", hover)
		button.pressed.connect(_on_upgrade_button_pressed.bind(str(choice.get("id", ""))))
		upgrade_buttons_container.add_child(button)
	upgrade_panel.visible = true

func _on_upgrade_button_pressed(upgrade_id: String) -> void:
	hide_upgrade_offer()
	upgrade_selected.emit(upgrade_id)

func hide_upgrade_offer() -> void:
	if is_instance_valid(upgrade_panel):
		upgrade_panel.visible = false

func set_lifetime_stats(expeditions: int, absorbed: int, protoplanets: int = 0) -> void:
	lifetime_expeditions = expeditions
	lifetime_collected = absorbed
	lifetime_protoplanets = protoplanets

func _make_menu_button(caption: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0.0, 54.0 if primary else 46.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 17 if primary else 14)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.035, 0.32, 0.52, 0.94) if primary else Color(0.045, 0.105, 0.18, 0.92)
	normal.border_color = Color(0.25, 0.78, 1.0, 0.9) if primary else Color(0.22, 0.48, 0.68, 0.72)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(9)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.055, 0.43, 0.66, 1.0) if primary else Color(0.07, 0.17, 0.27, 1.0)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.02, 0.22, 0.36, 1.0)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", Color(0.91, 0.97, 1.0))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	return button

func _on_new_expedition_pressed() -> void:
	start_requested.emit()

func _on_settings_pressed() -> void:
	settings_requested.emit()

func _update_menu_visibility() -> void:
	if is_instance_valid(menu_panel):
		menu_panel.visible = not game_started and not game_over

func set_game_state(started: bool, is_over: bool, mass: float, stage: String, collected: int, integrity: float, current_score: int, record: int, objective: String = "RECOLECTA MATERIA", progress: float = 0.0, target: float = 6.0, victory: bool = false) -> void:
	game_started = started
	game_over = is_over
	player_mass = mass
	evolution_stage = stage
	collected_count = collected
	player_integrity = clampf(integrity, 0.0, 100.0)
	score = current_score
	best_score = record
	objective_title = objective
	objective_progress = progress
	objective_target = maxf(target, 0.01)
	expedition_victory = victory
	_update_menu_visibility()
	if is_instance_valid(pause_button):
		pause_button.visible = started and not is_over
	if is_instance_valid(menu_panel):
		var record_label := menu_panel.find_child("RecordLabel", true, false) as Label
		if is_instance_valid(record_label):
			record_label.text = "BEST GROWTH  %06d" % best_score
	queue_redraw()

func cancel_controls() -> void:
	joystick_touch_id = -1
	brake_touch_id = -1
	joystick_direction = Vector2.ZERO
	brake_active = false
	mouse_joystick_active = false
	mouse_brake_active = false
	joystick_changed.emit(Vector2.ZERO)
	brake_changed.emit(false)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	# Android fallback: if the menu's child controls fail to receive a touch
	# because of viewport scaling, any unclaimed tap starts the expedition.
	# Actual buttons remain interactive and consume their own input first.
	if not game_started and not game_over:
		if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
			start_requested.emit()
			accept_event()
		elif event is InputEventMouseButton:
			var menu_click := event as InputEventMouseButton
			if menu_click.button_index == MOUSE_BUTTON_LEFT and menu_click.pressed:
				start_requested.emit()
				accept_event()
		return
	if event is InputEventScreenTouch:
		_handle_screen_touch(event as InputEventScreenTouch)
		accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if game_started and drag.index == joystick_touch_id:
			_update_joystick(drag.position)
			accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_mouse_button(event as InputEventMouseButton)
		accept_event()
	elif event is InputEventMouseMotion and mouse_joystick_active:
		_update_joystick((event as InputEventMouseMotion).position)
		accept_event()

func _handle_screen_touch(touch: InputEventScreenTouch) -> void:
	if not game_started and not game_over:
		return
	if touch.pressed:
		if game_over:
			restart_requested.emit()
			return
		if touch.position.x >= size.x * 0.68:
			if brake_touch_id == -1:
				brake_touch_id = touch.index
				brake_active = true
				brake_changed.emit(true)
		elif touch.position.x <= size.x * 0.58 and joystick_touch_id == -1:
			joystick_touch_id = touch.index
			joystick_origin = touch.position
			joystick_direction = Vector2.ZERO
			joystick_changed.emit(Vector2.ZERO)
	else:
		if touch.index == joystick_touch_id:
			joystick_touch_id = -1
			joystick_direction = Vector2.ZERO
			joystick_changed.emit(Vector2.ZERO)
		if touch.index == brake_touch_id:
			brake_touch_id = -1
			brake_active = false
			brake_changed.emit(false)
	queue_redraw()

func _handle_mouse_button(event: InputEventMouseButton) -> void:
	if not game_started and not game_over:
		return
	if event.pressed:
		if game_over:
			restart_requested.emit()
			return
		if event.position.x >= size.x * 0.68:
			mouse_brake_active = true
			brake_active = true
			brake_changed.emit(true)
		elif event.position.x <= size.x * 0.58:
			mouse_joystick_active = true
			joystick_origin = event.position
			joystick_direction = Vector2.ZERO
			joystick_changed.emit(Vector2.ZERO)
	else:
		if mouse_joystick_active:
			mouse_joystick_active = false
			joystick_direction = Vector2.ZERO
			joystick_changed.emit(Vector2.ZERO)
		if mouse_brake_active:
			mouse_brake_active = false
			brake_active = false
			brake_changed.emit(false)
	queue_redraw()

func _update_joystick(position: Vector2) -> void:
	joystick_direction = (position - joystick_origin).limit_length(JOYSTICK_RADIUS) / JOYSTICK_RADIUS
	joystick_changed.emit(joystick_direction)
	queue_redraw()

func _draw() -> void:
	if not game_started:
		return
	if game_over:
		_draw_game_over()
	else:
		_draw_hud()
		_draw_touch_controls()

func _draw_hud() -> void:
	var left_panel := Rect2(22.0, 18.0, 270.0, 154.0)
	draw_rect(left_panel, Color(0.012, 0.025, 0.055, 0.76))
	draw_rect(left_panel, Color(0.20, 0.48, 0.70, 0.45), false, 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(38.0, 46.0), "ASTEROID SURVIVOR", HORIZONTAL_ALIGNMENT_LEFT, 240.0, 16, Color(0.72, 0.86, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(38.0, 80.0), "MASS  %.2f" % player_mass, HORIZONTAL_ALIGNMENT_LEFT, 240.0, 25, Color(0.95, 0.98, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(38.0, 105.0), evolution_stage, HORIZONTAL_ALIGNMENT_LEFT, 245.0, 13, Color(0.43, 0.75, 0.98))
	draw_string(ThemeDB.fallback_font, Vector2(38.0, 132.0), "MATTER  %03d" % collected_count, HORIZONTAL_ALIGNMENT_LEFT, 240.0, 14, Color(0.68, 0.78, 0.92))
	draw_rect(Rect2(38.0, 145.0, 225.0, 7.0), Color(0.12, 0.18, 0.27, 0.95))
	draw_rect(Rect2(38.0, 145.0, 225.0 * player_integrity / 100.0, 7.0), Color(0.28, 0.82, 0.72, 0.98))
	draw_string(ThemeDB.fallback_font, Vector2(size.x - 330.0, 43.0), "BEST  %06d" % best_score, HORIZONTAL_ALIGNMENT_RIGHT, 190.0, 17, Color(0.55, 0.70, 0.9))
	var objective_rect := Rect2(size.x - 365.0, 58.0, 340.0, 74.0)
	draw_rect(objective_rect, Color(0.008, 0.025, 0.055, 0.76))
	draw_rect(objective_rect, Color(0.18, 0.55, 0.76, 0.48), false, 1.0)
	draw_string(ThemeDB.fallback_font, objective_rect.position + Vector2(12.0, 23.0), "OBJETIVO  /  " + objective_title, HORIZONTAL_ALIGNMENT_LEFT, 315.0, 12, Color(0.57, 0.84, 1.0))
	draw_rect(Rect2(objective_rect.position + Vector2(12.0, 38.0), Vector2(315.0, 8.0)), Color(0.12, 0.20, 0.30, 0.95))
	draw_rect(Rect2(objective_rect.position + Vector2(12.0, 38.0), Vector2(315.0 * clampf(objective_progress / objective_target, 0.0, 1.0), 8.0)), Color(0.24, 0.78, 0.96, 0.98))
	draw_string(ThemeDB.fallback_font, objective_rect.position + Vector2(12.0, 64.0), "EXPEDICIONES  %03d     MATERIA  %05d" % [lifetime_expeditions, lifetime_collected], HORIZONTAL_ALIGNMENT_LEFT, 315.0, 10, Color(0.48, 0.63, 0.78))

func _draw_touch_controls() -> void:
	var joystick_center := joystick_origin if joystick_touch_id != -1 or mouse_joystick_active else Vector2(132.0, size.y - 126.0)
	draw_circle(joystick_center, JOYSTICK_RADIUS, Color(0.22, 0.43, 0.62, 0.15))
	draw_arc(joystick_center, JOYSTICK_RADIUS, 0.0, TAU, 36, Color(0.5, 0.76, 0.95, 0.48), 2.0)
	draw_circle(joystick_center + joystick_direction * 38.0, JOYSTICK_KNOB_RADIUS, Color(0.48, 0.75, 0.94, 0.48))
	var brake_center := Vector2(size.x - 124.0, size.y - 126.0)
	draw_circle(brake_center, 48.0, Color(0.28, 0.48, 0.66, 0.18 if not brake_active else 0.44))
	draw_arc(brake_center, 48.0, 0.0, TAU, 32, Color(0.58, 0.78, 0.94, 0.56), 2.0)
	draw_string(ThemeDB.fallback_font, brake_center + Vector2(-23.0, 5.0), "BRAKE", HORIZONTAL_ALIGNMENT_LEFT, 60.0, 13, Color(0.85, 0.93, 1.0, 0.92))

func _draw_game_over() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.008, 0.014, 0.035, 0.84))
	var panel_width := minf(size.x - 40.0, 600.0)
	var panel_height := minf(size.y - 40.0, 340.0)
	var panel := Rect2((size - Vector2(panel_width, panel_height)) * 0.5, Vector2(panel_width, panel_height))
	draw_rect(panel, Color(0.018, 0.035, 0.075, 0.96))
	draw_rect(panel, Color(0.25, 0.55, 0.78, 0.78), false, 2.0)
	var result_title := "PROTO-PLANET FORMED" if expedition_victory else "ASTEROID SHATTERED"
	draw_string(ThemeDB.fallback_font, Vector2(0.0, panel.position.y + 100.0), result_title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, Color(0.52, 0.91, 1.0) if expedition_victory else Color(0.88, 0.95, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(0.0, panel.position.y + 158.0), "GROWTH SCORE  %06d" % score, HORIZONTAL_ALIGNMENT_CENTER, size.x, 21, Color(0.35, 0.82, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(0.0, panel.position.y + 198.0), "MATTER ABSORBED  %d" % collected_count, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Color(0.65, 0.78, 0.95))
	draw_string(ThemeDB.fallback_font, Vector2(0.0, panel.position.y + 230.0), "LIFETIME  %d EXPEDITIONS  /  %d PROTO-PLANETS" % [lifetime_expeditions, lifetime_protoplanets], HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color(0.48, 0.72, 0.91))
	draw_string(ThemeDB.fallback_font, Vector2(0.0, panel.position.y + 254.0), "TOTAL MATTER  %d" % lifetime_collected, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color(0.48, 0.72, 0.91))
	draw_string(ThemeDB.fallback_font, Vector2(0.0, panel.position.y + panel.size.y - 52.0), "TAP TO RESTART", HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color(1.0, 1.0, 1.0))
