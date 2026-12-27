extends Node2D

## Asteroid-led survival prototype: inertial movement, collectible matter and growth.
## Godot 4.3 / Compatibility renderer / landscape mobile.

const WORLD_SIZE := Vector2(1280.0, 720.0)
const BASE_ACCELERATION := 300.0
const BASE_MAX_SPEED := 350.0
const SPACE_DRAG := 13.0
const MAX_FRAGMENTS := 42
const FRAGMENT_DESPAWN_DISTANCE := 1750.0
const DAMAGE_COOLDOWN := 1.15
const ABSORPTION_EFFECT_DURATION := 0.42

var player_position := Vector2.ZERO
var player_velocity := Vector2.ZERO
var player_mass := 1.0
var player_radius := 20.0
var player_integrity := 100.0
var player_shape := PackedVector2Array()
var player_outline := PackedVector2Array()
var fragments: Array[Dictionary] = []
var absorption_effects: Array[Dictionary] = []
var stars: Array[Vector3] = []

var score := 0
var best_score := 0
var collected_count := 0
var elapsed := 0.0
var spawn_timer := 0.0
var damage_timer := 0.0
var game_started := false
var game_over := false
var settings_menu_open := false
var joystick_active := false
var joystick_direction := Vector2.ZERO
var joystick_start_screen := Vector2.ZERO
var brake_active := false
var camera: Camera2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	randomize()
	camera = Camera2D.new()
	camera.name = "WorldCamera"
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 5.0
	add_child(camera)
	camera.make_current()
	get_viewport().size_changed.connect(_on_viewport_resized)
	get_node("SettingsMenu").menu_visibility_changed.connect(_on_settings_menu_visibility_changed)
	SettingsManager.settings_changed.connect(_on_graphics_settings_changed)
	_sync_graphics_settings()
	_load_best_score()
	_reset_game(false)

func _reset_game(start_immediately: bool = true) -> void:
	game_started = start_immediately
	game_over = false
	player_position = Vector2.ZERO
	player_velocity = Vector2.ZERO
	player_mass = 1.0
	player_integrity = 100.0
	_refresh_player_shape()
	fragments.clear()
	absorption_effects.clear()
	score = 0
	collected_count = 0
	elapsed = 0.0
	spawn_timer = 0.45
	damage_timer = 0.0
	joystick_active = false
	joystick_direction = Vector2.ZERO
	brake_active = false
	if is_instance_valid(camera):
		camera.global_position = player_position
		camera.reset_smoothing()
	if start_immediately:
		for i in range(14):
			_spawn_fragment(_random_spawn_position(230.0, 760.0))
	queue_redraw()

func _process(delta: float) -> void:
	if settings_menu_open or game_over:
		return
	elapsed += delta
	if not game_started:
		_update_stars(delta)
		queue_redraw()
		return

	damage_timer = maxf(0.0, damage_timer - delta)
	_update_player_movement(delta)
	if is_instance_valid(camera):
		camera.global_position = player_position
	_update_fragment_spawning(delta)
	_update_fragments(delta)
	_update_absorption_effects(delta)
	_update_stars(delta)
	queue_redraw()

func _update_player_movement(delta: float) -> void:
	var direction := joystick_direction
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		direction.x -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		direction.x += 1.0
	if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
		direction.y -= 1.0
	if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
		direction.y += 1.0
	if direction.length_squared() > 1.0:
		direction = direction.normalized()

	var mass_factor := pow(maxf(player_mass, 1.0), 0.12)
	var acceleration := BASE_ACCELERATION / mass_factor
	var maximum_speed := BASE_MAX_SPEED / pow(maxf(player_mass, 1.0), 0.07)
	if direction.length_squared() > 0.001:
		player_velocity += direction * acceleration * delta
	else:
		player_velocity = player_velocity.move_toward(Vector2.ZERO, SPACE_DRAG * delta)

	if brake_active or Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_SPACE):
		player_velocity = player_velocity.move_toward(Vector2.ZERO, 260.0 * delta)
	player_velocity = player_velocity.limit_length(maximum_speed)
	player_position += player_velocity * delta

func _update_fragment_spawning(delta: float) -> void:
	spawn_timer -= delta
	if spawn_timer > 0.0 or fragments.size() >= MAX_FRAGMENTS:
		return
	_spawn_fragment(_random_spawn_position(520.0, 900.0))
	spawn_timer = maxf(0.58, 1.12 - elapsed * 0.008)

func _random_spawn_position(min_distance: float, max_distance: float) -> Vector2:
	var angle := randf_range(0.0, TAU)
	var distance := randf_range(min_distance, max_distance)
	return player_position + Vector2.RIGHT.rotated(angle) * distance

func _spawn_fragment(position: Vector2, forced_radius: float = -1.0, forced_mass: float = -1.0, forced_material: String = "") -> void:
	if fragments.size() >= MAX_FRAGMENTS:
		return
	var radius := forced_radius if forced_radius > 0.0 else randf_range(5.0, 11.0)
	var material := forced_material if not forced_material.is_empty() else _random_material()
	var fragment_mass := forced_mass if forced_mass > 0.0 else radius * (0.026 if radius < 13.0 else 0.034)
	var shape := _build_rock_shape(radius, randi_range(7, 10))
	var outline := shape.duplicate()
	outline.append(shape[0])
	fragments.append({
		"position": position,
		"velocity": Vector2(randf_range(-24.0, 24.0), randf_range(-24.0, 24.0)),
		"radius": radius,
		"mass": fragment_mass,
		"material": material,
		"shape": shape,
		"outline": outline,
		"rotation": randf_range(0.0, TAU),
		"spin": randf_range(-0.55, 0.55)
	})

func _random_material() -> String:
	var roll := randf()
	if roll < 0.62:
		return "silicate"
	if roll < 0.84:
		return "metal"
	if roll < 0.96:
		return "ice"
	return "crystal"

func _update_fragments(delta: float) -> void:
	for i in range(fragments.size() - 1, -1, -1):
		var fragment: Dictionary = fragments[i]
		fragment.position += fragment.velocity * delta
		fragment.rotation += fragment.spin * delta
		var fragment_position: Vector2 = fragment.position
		var distance_squared: float = fragment_position.distance_squared_to(player_position)
		if distance_squared > FRAGMENT_DESPAWN_DISTANCE * FRAGMENT_DESPAWN_DISTANCE:
			fragments.remove_at(i)
			continue
		var contact_distance := player_radius + float(fragment.radius)
		if distance_squared <= contact_distance * contact_distance:
			if _can_absorb_fragment(float(fragment.radius)):
				_absorb_fragment(i)
				continue
			elif damage_timer <= 0.0:
				_apply_collision_damage(fragment)
				fragment = fragments[i]
		fragments[i] = fragment

func _can_absorb_fragment(fragment_radius: float) -> bool:
	return fragment_radius < player_radius * 0.78

func _absorb_fragment(index: int) -> void:
	if index < 0 or index >= fragments.size():
		return
	var fragment: Dictionary = fragments[index]
	player_mass += float(fragment.mass)
	collected_count += 1
	score += int(round(float(fragment.mass) * 100.0))
	_spawn_absorption_effect(fragment.position, str(fragment.material))
	fragments.remove_at(index)
	_refresh_player_shape()
	if score > best_score:
		best_score = score
	queue_redraw()

func _apply_collision_damage(fragment: Dictionary) -> void:
	var fragment_position: Vector2 = fragment.position
	var fragment_radius := float(fragment.radius)
	var severity := clampf(fragment_radius / maxf(player_radius, 1.0), 0.7, 1.8)
	var damage := 12.0 * severity
	player_integrity = maxf(0.0, player_integrity - damage)
	damage_timer = DAMAGE_COOLDOWN
	var impact_direction := (player_position - fragment_position).normalized()
	if impact_direction == Vector2.ZERO:
		impact_direction = Vector2.UP
	player_velocity += impact_direction * (75.0 + 35.0 * severity)
	if player_integrity <= 0.0:
		game_over = true
		_record_best_score()

func _refresh_player_shape() -> void:
	player_radius = clampf(20.0 * pow(maxf(player_mass, 1.0), 0.32), 20.0, 84.0)
	player_shape = _build_rock_shape(player_radius, 13)
	player_outline = player_shape.duplicate()
	player_outline.append(player_shape[0])

func _build_rock_shape(radius: float, vertex_count: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	var angle_offset := randf_range(0.0, TAU)
	for i in range(vertex_count):
		var angle := angle_offset + TAU * float(i) / float(vertex_count)
		var irregularity := randf_range(0.78, 1.12)
		points.append(Vector2.RIGHT.rotated(angle) * radius * irregularity)
	return points

func _spawn_absorption_effect(position: Vector2, material: String) -> void:
	if not bool(SettingsManager.get_setting("explosion_effects", true)):
		return
	if absorption_effects.size() >= 12:
		absorption_effects.pop_front()
	absorption_effects.append({"position": position, "age": 0.0, "material": material})

func _update_absorption_effects(delta: float) -> void:
	for i in range(absorption_effects.size() - 1, -1, -1):
		var effect: Dictionary = absorption_effects[i]
		effect.age = float(effect.age) + delta
		if float(effect.age) >= ABSORPTION_EFFECT_DURATION:
			absorption_effects.remove_at(i)
		else:
			absorption_effects[i] = effect

func _update_stars(_delta: float) -> void:
	for i in range(stars.size()):
		var star: Vector3 = stars[i]
		var star_position := Vector2(star.x, star.y)
		if star_position.distance_squared_to(player_position) > 1850.0 * 1850.0:
			star.x = player_position.x + randf_range(-1500.0, 1500.0)
			star.y = player_position.y + randf_range(-1000.0, 1000.0)
		stars[i] = star

func _draw() -> void:
	_draw_background()
	if not game_started:
		_draw_title_screen()
		return
	_draw_fragments()
	_draw_absorption_effects()
	if not game_over:
		_draw_player()
	_draw_hud()
	_draw_touch_controls()
	if game_over:
		_draw_game_over()

func _draw_background() -> void:
	draw_rect(Rect2(player_position - Vector2(1900.0, 1200.0), Vector2(3800.0, 2400.0)), Color(0.008, 0.014, 0.035))
	for star in stars:
		var size := float(star.z)
		draw_circle(Vector2(star.x, star.y), size, Color(0.58, 0.73, 1.0, 0.22 + size * 0.16))
	if bool(SettingsManager.get_setting("nebula_glow", true)):
		draw_circle(player_position + Vector2(520.0, 390.0), 560.0, Color(0.08, 0.12, 0.34, 0.055))
		draw_circle(player_position + Vector2(-620.0, -350.0), 420.0, Color(0.12, 0.055, 0.22, 0.045))

func _draw_title_screen() -> void:
	var title_rock_position := player_position + Vector2(0.0, 105.0)
	_draw_rock(title_rock_position, player_radius, elapsed * 0.12, "silicate", player_shape, player_outline, true)
	var screen_origin := _screen_to_world(Vector2.ZERO)
	var viewport_size := get_viewport_rect().size
	var left := screen_origin.x
	var top := screen_origin.y
	draw_string(ThemeDB.fallback_font, Vector2(left, top + 178.0), "ASTEROID SURVIVOR", HORIZONTAL_ALIGNMENT_CENTER, viewport_size.x, 48, Color(0.78, 0.93, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(left, top + 220.0), "SURVIVE  •  EXPLORE  •  EVOLVE", HORIZONTAL_ALIGNMENT_CENTER, viewport_size.x, 19, Color(0.38, 0.76, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(left, top + 360.0), "YOU ARE THE ASTEROID", HORIZONTAL_ALIGNMENT_CENTER, viewport_size.x, 23, Color(0.82, 0.9, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(left, top + 397.0), "ABSORB SMALLER FRAGMENTS TO GROW", HORIZONTAL_ALIGNMENT_CENTER, viewport_size.x, 16, Color(0.55, 0.69, 0.86))
	draw_string(ThemeDB.fallback_font, Vector2(left, top + 570.0), "TAP TO BEGIN EXPEDITION", HORIZONTAL_ALIGNMENT_CENTER, viewport_size.x, 25, Color(0.35, 0.88, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(left, top + 612.0), "BEST GROWTH  %06d" % best_score, HORIZONTAL_ALIGNMENT_CENTER, viewport_size.x, 17, Color(0.66, 0.78, 0.94))

func _draw_rock(position: Vector2, radius: float, rotation: float, material: String, shape: PackedVector2Array, outline: PackedVector2Array, is_player: bool) -> void:
	draw_set_transform(position, rotation, Vector2.ONE)
	var base_color := _material_color(material)
	draw_colored_polygon(shape, base_color)
	var facet_color := base_color.lightened(0.16)
	var shadow_color := base_color.darkened(0.32)
	for i in range(0, shape.size(), 3):
		var next_index := (i + 2) % shape.size()
		var facet := PackedVector2Array([Vector2.ZERO, shape[i] * 0.82, shape[next_index] * 0.58])
		draw_colored_polygon(facet, facet_color if i % 2 == 0 else shadow_color)
	if bool(SettingsManager.get_setting("detailed_asteroids", true)):
		draw_polyline(outline, Color(0.76, 0.84, 0.92, 0.82), 1.7 if is_player else 1.0, true)
	draw_circle(Vector2(-radius * 0.24, -radius * 0.18), radius * 0.13, Color(0.035, 0.045, 0.065, 0.42))
	draw_arc(Vector2(radius * 0.25, radius * 0.18), radius * 0.2, 0.2, 2.8, 16, Color(0.9, 0.92, 1.0, 0.16), 1.2)
	if is_player and player_mass >= 5.0:
		draw_circle(Vector2(radius * 0.48, -radius * 0.36), radius * 0.075, Color(0.36, 0.82, 1.0, 0.9))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_fragments() -> void:
	for fragment in fragments:
		var shape: PackedVector2Array = fragment.shape
		var outline: PackedVector2Array = fragment.outline
		_draw_rock(fragment.position, float(fragment.radius), float(fragment.rotation), str(fragment.material), shape, outline, false)
		if _can_absorb_fragment(float(fragment.radius)):
			draw_arc(fragment.position, float(fragment.radius) + 3.0, 0.0, TAU, 18, Color(0.34, 0.88, 1.0, 0.35), 1.0)

func _draw_player() -> void:
	if damage_timer > 0.0 and fposmod(elapsed * 15.0, 2.0) < 1.0:
		return
	_draw_rock(player_position, player_radius, elapsed * 0.08, "silicate", player_shape, player_outline, true)
	if player_mass >= 3.0:
		for i in range(mini(4, int(player_mass / 3.0))):
			var orbit_angle := elapsed * 0.7 + TAU * float(i) / 4.0
			var orbit_position := player_position + Vector2.RIGHT.rotated(orbit_angle) * (player_radius + 10.0)
			draw_circle(orbit_position, 3.0 + minf(player_mass * 0.08, 3.0), Color(0.55, 0.78, 0.96, 0.8))

func _draw_absorption_effects() -> void:
	for effect in absorption_effects:
		var progress := clampf(float(effect.age) / ABSORPTION_EFFECT_DURATION, 0.0, 1.0)
		var radius := lerpf(5.0, 34.0, progress)
		var color := _material_color(str(effect.material))
		draw_arc(effect.position, radius, 0.0, TAU, 24, Color(color.r, color.g, color.b, 1.0 - progress), 2.0)

func _draw_hud() -> void:
	var screen_origin := _screen_to_world(Vector2.ZERO)
	var viewport_size := get_viewport_rect().size
	var left := screen_origin.x
	var top := screen_origin.y
	draw_string(ThemeDB.fallback_font, Vector2(left + 34.0, top + 42.0), "ASTEROID SURVIVOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.72, 0.86, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(left + 34.0, top + 75.0), "MASS  %.2f" % player_mass, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color(0.95, 0.98, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(left + 34.0, top + 103.0), _evolution_stage(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.43, 0.75, 0.98))
	draw_string(ThemeDB.fallback_font, Vector2(left + 34.0, top + 137.0), "MATTER  %03d" % collected_count, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.68, 0.78, 0.92))
	draw_rect(Rect2(left + 34.0, top + 151.0, 190.0, 8.0), Color(0.12, 0.18, 0.27, 0.9))
	draw_rect(Rect2(left + 34.0, top + 151.0, 190.0 * player_integrity / 100.0, 8.0), Color(0.28, 0.82, 0.72, 0.95))
	draw_string(ThemeDB.fallback_font, Vector2(left + 34.0, top + viewport_size.y - 26.0), "STEER: LEFT STICK  •  BRAKE: RIGHT BUTTON", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.55, 0.68, 0.82, 0.9))
	draw_string(ThemeDB.fallback_font, Vector2(left + viewport_size.x - 225.0, top + 42.0), "BEST  %06d" % best_score, HORIZONTAL_ALIGNMENT_RIGHT, 190.0, 17, Color(0.55, 0.7, 0.9))

func _draw_touch_controls() -> void:
	var viewport_size := get_viewport_rect().size
	var joystick_screen := joystick_start_screen if joystick_active else Vector2(145.0, viewport_size.y - 145.0)
	var joystick_world := _screen_to_world(joystick_screen)
	draw_circle(joystick_world, 62.0, Color(0.22, 0.43, 0.62, 0.15))
	draw_arc(joystick_world, 62.0, 0.0, TAU, 36, Color(0.5, 0.76, 0.95, 0.4), 2.0)
	var knob_world := joystick_world + joystick_direction * 38.0
	draw_circle(knob_world, 23.0, Color(0.48, 0.75, 0.94, 0.42))
	var brake_screen := Vector2(viewport_size.x - 125.0, viewport_size.y - 135.0)
	var brake_world := _screen_to_world(brake_screen)
	draw_circle(brake_world, 48.0, Color(0.28, 0.48, 0.66, 0.18 if not brake_active else 0.42))
	draw_arc(brake_world, 48.0, 0.0, TAU, 32, Color(0.58, 0.78, 0.94, 0.48), 2.0)
	draw_string(ThemeDB.fallback_font, brake_world + Vector2(-22.0, 6.0), "BRAKE", HORIZONTAL_ALIGNMENT_LEFT, 60.0, 13, Color(0.85, 0.93, 1.0, 0.85))

func _draw_game_over() -> void:
	var screen_origin := _screen_to_world(Vector2.ZERO)
	var viewport_size := get_viewport_rect().size
	var left := screen_origin.x
	var top := screen_origin.y
	draw_rect(Rect2(screen_origin, viewport_size), Color(0.008, 0.014, 0.035, 0.82))
	draw_string(ThemeDB.fallback_font, Vector2(left, top + 300.0), "ASTEROID SHATTERED", HORIZONTAL_ALIGNMENT_CENTER, viewport_size.x, 39, Color(0.88, 0.95, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(left, top + 355.0), "GROWTH SCORE  %06d" % score, HORIZONTAL_ALIGNMENT_CENTER, viewport_size.x, 22, Color(0.35, 0.82, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(left, top + 395.0), "MATTER ABSORBED  %d" % collected_count, HORIZONTAL_ALIGNMENT_CENTER, viewport_size.x, 18, Color(0.65, 0.78, 0.95))
	draw_string(ThemeDB.fallback_font, Vector2(left, top + 465.0), "TAP TO RESTART", HORIZONTAL_ALIGNMENT_CENTER, viewport_size.x, 20, Color(1.0, 1.0, 1.0))

func _evolution_stage() -> String:
	if player_mass < 2.5:
		return "STAGE 01  •  FRAGMENT"
	if player_mass < 6.0:
		return "STAGE 02  •  YOUNG ASTEROID"
	if player_mass < 14.0:
		return "STAGE 03  •  MATURE ASTEROID"
	if player_mass < 30.0:
		return "STAGE 04  •  GIANT ASTEROID"
	return "STAGE 05  •  PROTOPLANET"

func _material_color(material: String) -> Color:
	match material:
		"metal":
			return Color(0.42, 0.55, 0.66)
		"ice":
			return Color(0.38, 0.72, 0.88)
		"crystal":
			return Color(0.63, 0.48, 0.9)
		_:
			return Color(0.43, 0.39, 0.36)

func _load_best_score() -> void:
	var config := ConfigFile.new()
	if config.load("user://progression.cfg") == OK:
		best_score = maxi(0, int(config.get_value("progression", "best_score", 0)))

func _record_best_score(persist: bool = true) -> void:
	if score <= best_score:
		return
	best_score = score
	if not persist:
		return
	var config := ConfigFile.new()
	config.set_value("progression", "best_score", best_score)
	var error := config.save("user://progression.cfg")
	if error != OK:
		push_warning("Could not save best growth score. Error code: %s" % error)

func _unhandled_input(event: InputEvent) -> void:
	if settings_menu_open:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			get_node("SettingsMenu").call("_close_menu")
		return

	if event is InputEventScreenTouch:
		if event.pressed:
			if game_over:
				_reset_game()
			elif not game_started:
				game_started = true
				for i in range(14):
					_spawn_fragment(_random_spawn_position(230.0, 760.0))
			elif event.position.x > get_viewport_rect().size.x * 0.68:
				brake_active = true
			else:
				joystick_active = true
				joystick_start_screen = event.position
				joystick_direction = Vector2.ZERO
		else:
			joystick_active = false
			joystick_direction = Vector2.ZERO
			brake_active = false
	elif event is InputEventScreenDrag and game_started and not game_over:
		if joystick_active:
			var drag: Vector2 = event.position - joystick_start_screen
			joystick_direction = drag.limit_length(62.0) / 62.0
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if game_over:
				_reset_game()
			elif not game_started:
				game_started = true
				for i in range(14):
					_spawn_fragment(_random_spawn_position(230.0, 760.0))
			elif event.position.x > get_viewport_rect().size.x * 0.68:
				brake_active = true
			else:
				joystick_active = true
				joystick_start_screen = event.position
				joystick_direction = Vector2.ZERO
		else:
			joystick_active = false
			joystick_direction = Vector2.ZERO
			brake_active = false
	elif event is InputEventMouseMotion and game_started and not game_over and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if joystick_active:
			var drag: Vector2 = event.position - joystick_start_screen
			joystick_direction = drag.limit_length(62.0) / 62.0
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			var settings_menu: Node = get_node("SettingsMenu")
			if settings_menu_open:
				settings_menu.call("_close_menu")
			else:
				settings_menu.call("_open_menu")
		elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			if game_over:
				_reset_game()
			elif not game_started:
				game_started = true
				for i in range(14):
					_spawn_fragment(_random_spawn_position(230.0, 760.0))

func _screen_to_world(screen_position: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen_position

func _on_viewport_resized() -> void:
	queue_redraw()

func _sync_graphics_settings() -> void:
	var desired_star_count := int(SettingsManager.get_setting("background_stars", 110))
	while stars.size() < desired_star_count:
		stars.append(Vector3(player_position.x + randf_range(-1500.0, 1500.0), player_position.y + randf_range(-1000.0, 1000.0), randf_range(0.5, 2.2)))
	while stars.size() > desired_star_count:
		stars.pop_back()
	queue_redraw()

func _on_graphics_settings_changed() -> void:
	_sync_graphics_settings()

func _on_settings_menu_visibility_changed(is_open: bool) -> void:
	settings_menu_open = is_open
	joystick_active = false
	joystick_direction = Vector2.ZERO
	brake_active = false
