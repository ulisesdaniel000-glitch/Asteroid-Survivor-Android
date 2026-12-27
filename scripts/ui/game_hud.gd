extends Control

## Screen-space HUD and touch input. This Control lives under a CanvasLayer,
## so its drawing and hit areas are independent from the world Camera2D.

signal joystick_changed(direction: Vector2)
signal brake_changed(active: bool)
signal start_requested
signal restart_requested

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

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	queue_redraw()

func set_game_state(started: bool, is_over: bool, mass: float, stage: String, collected: int, integrity: float, current_score: int, record: int) -> void:
	game_started = started
	game_over = is_over
	player_mass = mass
	evolution_stage = stage
	collected_count = collected
	player_integrity = clampf(integrity, 0.0, 100.0)
	score = current_score
	best_score = record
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
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		_handle_screen_touch(touch)
		accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == joystick_touch_id:
			_update_joystick(drag.position)
			accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_button := event as InputEventMouseButton
		_handle_mouse_button(mouse_button)
		accept_event()
	elif event is InputEventMouseMotion and mouse_joystick_active:
		var mouse_motion := event as InputEventMouseMotion
		_update_joystick(mouse_motion.position)
		accept_event()

func _handle_screen_touch(touch: InputEventScreenTouch) -> void:
	if touch.pressed:
		if game_over:
			restart_requested.emit()
			return
		if not game_started:
			start_requested.emit()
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
	if event.pressed:
		if game_over:
			restart_requested.emit()
			return
		if not game_started:
			start_requested.emit()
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
		_draw_title_screen()
	elif game_over:
		_draw_game_over()
	else:
		_draw_hud()
		_draw_touch_controls()

func _draw_title_screen() -> void:
	var panel_width := minf(size.x - 40.0, 700.0)
	var panel_height := minf(size.y - 40.0, 430.0)
	var panel := Rect2((size - Vector2(panel_width, panel_height)) * 0.5, Vector2(panel_width, panel_height))
	draw_rect(panel, Color(0.012, 0.025, 0.055, 0.86))
	draw_rect(panel, Color(0.20, 0.55, 0.82, 0.72), false, 2.0)
	var center_x := size.x * 0.5
	draw_string(ThemeDB.fallback_font, Vector2(0.0, panel.position.y + 100.0), "ASTEROID SURVIVOR", HORIZONTAL_ALIGNMENT_CENTER, size.x, 46, Color(0.78, 0.93, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(0.0, panel.position.y + 142.0), "SURVIVE  •  EXPLORE  •  EVOLVE", HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color(0.38, 0.76, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(0.0, panel.position.y + 250.0), "YOU ARE THE ASTEROID", HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Color(0.86, 0.92, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(0.0, panel.position.y + 286.0), "ABSORB SMALLER FRAGMENTS TO GROW", HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color(0.58, 0.72, 0.88))
	draw_string(ThemeDB.fallback_font, Vector2(0.0, panel.position.y + panel.size.y - 82.0), "TAP TO BEGIN EXPEDITION", HORIZONTAL_ALIGNMENT_CENTER, size.x, 23, Color(0.35, 0.88, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(0.0, panel.position.y + panel.size.y - 44.0), "BEST GROWTH  %06d" % best_score, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(0.66, 0.78, 0.94))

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
	draw_string(ThemeDB.fallback_font, Vector2(size.x - 225.0, 43.0), "BEST  %06d" % best_score, HORIZONTAL_ALIGNMENT_RIGHT, 190.0, 17, Color(0.55, 0.70, 0.9))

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
	draw_string(ThemeDB.fallback_font, Vector2(0.0, panel.position.y + 100.0), "ASTEROID SHATTERED", HORIZONTAL_ALIGNMENT_CENTER, size.x, 36, Color(0.88, 0.95, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(0.0, panel.position.y + 158.0), "GROWTH SCORE  %06d" % score, HORIZONTAL_ALIGNMENT_CENTER, size.x, 21, Color(0.35, 0.82, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(0.0, panel.position.y + 198.0), "MATTER ABSORBED  %d" % collected_count, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Color(0.65, 0.78, 0.95))
	draw_string(ThemeDB.fallback_font, Vector2(0.0, panel.position.y + panel.size.y - 52.0), "TAP TO RESTART", HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color(1.0, 1.0, 1.0))
